import '../data/grammar_quiz_history_repository.dart';
import 'grammar_quiz.dart';
import 'vocabulary_quiz_progress.dart' show QuizRecallEvidence;

final class GrammarQuizItemProgress {
  const GrammarQuizItemProgress({
    required this.question,
    required this.answerCount,
    required this.incorrectCount,
    required this.lastAnswerCorrect,
    required this.lastCompletedAt,
    required this.recallEvidence,
  });

  final GrammarQuizQuestion question;
  final int answerCount;
  final int incorrectCount;
  final bool lastAnswerCorrect;
  final DateTime lastCompletedAt;
  final QuizRecallEvidence recallEvidence;

  String get itemId => question.sourceId;
}

final class GrammarQuizProgress {
  GrammarQuizProgress._({
    required this.attemptCount,
    required this.serverAnswerCount,
    required this.serverCorrectCount,
    required this.currentAnswerCount,
    required this.currentCorrectCount,
    required this.eligibleCurrentItemCount,
    required List<GrammarQuizItemProgress> items,
    required List<GrammarQuizItemProgress> needsReview,
  }) : items = List.unmodifiable(items),
       needsReview = List.unmodifiable(needsReview);

  final int attemptCount;
  final int serverAnswerCount;
  final int serverCorrectCount;
  final int currentAnswerCount;
  final int currentCorrectCount;
  final int eligibleCurrentItemCount;
  final List<GrammarQuizItemProgress> items;
  final List<GrammarQuizItemProgress> needsReview;

  int get practicedCurrentItemCount => items.length;

  int get unpracticedCurrentItemCount =>
      eligibleCurrentItemCount - practicedCurrentItemCount;

  int get recallMilestoneCurrentItemCount =>
      items.where((item) => item.recallEvidence.milestoneReached).length;
}

final RegExp _grammarProgressUuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

/// Projects only validated server history that still matches the exact
/// current grammar item, version and ordered options. Empty current content
/// intentionally preserves server totals without inventing item-level recall.
GrammarQuizProgress deriveGrammarQuizProgress({
  required String level,
  required Iterable<GrammarQuizQuestion> currentQuestions,
  required Iterable<GrammarQuizHistoryRecord> history,
}) {
  if (level != 'N5' && level != 'N4') {
    throw const FormatException('Unsupported grammar progress level');
  }

  final questions = List<GrammarQuizQuestion>.of(currentQuestions);
  if (questions.length > GrammarQuizBuilder.maxSourceEntries) {
    throw const FormatException('Grammar progress source is too large');
  }

  final current = <String, GrammarQuizQuestion>{};
  for (final question in questions) {
    _validateCurrentGrammarQuestion(question);
    if (current.containsKey(question.sourceId)) {
      throw const FormatException('Duplicate current grammar identity');
    }
    current[question.sourceId] = question;
  }

  final records = List<GrammarQuizHistoryRecord>.of(history);
  if (records.length > 10000) {
    throw const FormatException('Grammar quiz history is too large');
  }

  final unique = <String, GrammarQuizHistoryRecord>{};
  for (final record in records) {
    _validateGrammarHistoryRecord(record, level);
    if (unique.containsKey(record.eventId)) {
      throw const FormatException('Duplicate grammar quiz event');
    }
    unique[record.eventId] = record;
  }

  final events = unique.values.toList()..sort(_compareGrammarEvents);
  final progressByItem = <String, GrammarQuizItemProgress>{};
  var serverAnswerCount = 0;
  var serverCorrectCount = 0;
  var currentAnswerCount = 0;
  var currentCorrectCount = 0;

  for (final event in events) {
    serverAnswerCount += event.answerCount;
    serverCorrectCount += event.correctCount;
    for (final answer in event.answers) {
      final question = current[answer.itemId];
      if (question == null || !_matchesCurrentGrammarAnswer(answer, question)) {
        continue;
      }

      final correct = answer.isCorrect;
      final previous = progressByItem[answer.itemId];
      final evidence =
          (previous?.recallEvidence ?? const QuizRecallEvidence.empty()).observe(
            correct: correct,
            completedAt: event.completedAt,
          );
      currentAnswerCount++;
      if (correct) currentCorrectCount++;
      progressByItem[answer.itemId] = GrammarQuizItemProgress(
        question: question,
        answerCount: (previous?.answerCount ?? 0) + 1,
        incorrectCount:
            (previous?.incorrectCount ?? 0) + (correct ? 0 : 1),
        lastAnswerCorrect: correct,
        lastCompletedAt: event.completedAt,
        recallEvidence: evidence,
      );
    }
  }

  final items = <GrammarQuizItemProgress>[];
  for (final question in questions) {
    final item = progressByItem[question.sourceId];
    if (item != null) items.add(item);
  }
  final needsReview = items.where((item) => !item.lastAnswerCorrect).toList()
    ..sort((left, right) {
      final errors = right.incorrectCount.compareTo(left.incorrectCount);
      if (errors != 0) return errors;
      final time = right.lastCompletedAt.compareTo(left.lastCompletedAt);
      return time == 0 ? left.itemId.compareTo(right.itemId) : time;
    });

  return GrammarQuizProgress._(
    attemptCount: events.length,
    serverAnswerCount: serverAnswerCount,
    serverCorrectCount: serverCorrectCount,
    currentAnswerCount: currentAnswerCount,
    currentCorrectCount: currentCorrectCount,
    eligibleCurrentItemCount: questions.length,
    items: items,
    needsReview: needsReview,
  );
}

void _validateCurrentGrammarQuestion(GrammarQuizQuestion question) {
  final optionIds = question.options.map((option) => option.id).toList();
  if (!_grammarProgressUuid.hasMatch(question.sourceId) ||
      question.contentVersion < 1 ||
      question.correctOptionId != question.sourceId ||
      question.options.length != GrammarQuizBuilder.optionCount ||
      question.correctOptionIndex < 0 ||
      question.correctOptionIndex >= question.options.length ||
      optionIds.toSet().length != optionIds.length ||
      optionIds[question.correctOptionIndex] != question.correctOptionId ||
      question.options.any(
        (option) =>
            !_grammarProgressUuid.hasMatch(option.id) ||
            option.contentVersion < 1,
      )) {
    throw const FormatException('Invalid current grammar question');
  }
}

void _validateGrammarHistoryRecord(
  GrammarQuizHistoryRecord record,
  String level,
) {
  if (!_grammarProgressUuid.hasMatch(record.eventId) ||
      record.level != level ||
      !record.completedAt.isUtc ||
      record.completedAt.year < 2000 ||
      record.completedAt.year > 2100 ||
      record.answerCount < 1 ||
      record.answerCount > GrammarQuizBuilder.maxQuestionsPerRound ||
      record.correctCount < 0 ||
      record.correctCount > record.answerCount ||
      record.answers.length != record.answerCount) {
    throw const FormatException('Invalid grammar progress history record');
  }

  var observedCorrect = 0;
  final seenItems = <String>{};
  for (final answer in record.answers) {
    final correctIndex = answer.choiceIds.indexOf(answer.correctOptionId);
    if (!_grammarProgressUuid.hasMatch(answer.itemId) ||
        answer.contentVersion < 1 ||
        answer.choiceIds.length != GrammarQuizBuilder.optionCount ||
        answer.choiceVersions.length != GrammarQuizBuilder.optionCount ||
        answer.choiceIds.toSet().length != answer.choiceIds.length ||
        answer.choiceVersions.any((version) => version < 1) ||
        !_grammarProgressUuid.hasMatch(answer.selectedOptionId) ||
        !_grammarProgressUuid.hasMatch(answer.correctOptionId) ||
        !answer.choiceIds.contains(answer.selectedOptionId) ||
        correctIndex < 0 ||
        answer.choiceVersions[correctIndex] != answer.contentVersion ||
        answer.correctOptionId != answer.itemId ||
        answer.isCorrect !=
            (answer.selectedOptionId == answer.correctOptionId) ||
        !seenItems.add(answer.itemId)) {
      throw const FormatException('Invalid grammar progress history answer');
    }
    observedCorrect += answer.isCorrect ? 1 : 0;
  }
  if (observedCorrect != record.correctCount) {
    throw const FormatException('Invalid grammar progress history totals');
  }
}

bool _matchesCurrentGrammarAnswer(
  GrammarQuizHistoryAnswer answer,
  GrammarQuizQuestion question,
) {
  if (answer.contentVersion != question.contentVersion ||
      answer.correctOptionId != question.correctOptionId ||
      answer.choiceIds.length != question.options.length ||
      answer.choiceVersions.length != question.options.length) {
    return false;
  }
  for (var index = 0; index < question.options.length; index++) {
    final option = question.options[index];
    if (answer.choiceIds[index] != option.id ||
        answer.choiceVersions[index] != option.contentVersion) {
      return false;
    }
  }
  return true;
}

int _compareGrammarEvents(
  GrammarQuizHistoryRecord left,
  GrammarQuizHistoryRecord right,
) {
  final time = left.completedAt.compareTo(right.completedAt);
  return time == 0 ? left.eventId.compareTo(right.eventId) : time;
}
