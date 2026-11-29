import 'vocabulary_quiz.dart';

final class VocabularyQuizHistoryConflict implements Exception {
  const VocabularyQuizHistoryConflict();
}

final class VocabularyQuizAttemptAnswer {
  VocabularyQuizAttemptAnswer({
    required this.itemId,
    required this.contentVersion,
    required List<String> choiceIds,
    required this.selectedOptionId,
    this.serverCorrectOptionId,
    this.serverIsCorrect,
  }) : choiceIds = List.unmodifiable(choiceIds);

  final String itemId;
  final int contentVersion;
  final List<String> choiceIds;
  final String selectedOptionId;

  /// Present only in a server-validated history projection, never in a request.
  final String? serverCorrectOptionId;
  final bool? serverIsCorrect;
}

final class VocabularyQuizAttempt {
  static const formatVersion = 'nd-quiz-attempt-1';

  VocabularyQuizAttempt({
    required this.eventId,
    required this.level,
    required this.completedAt,
    required List<VocabularyQuizAttemptAnswer> answers,
  }) : answers = List.unmodifiable(answers);

  final String eventId;
  final String level;
  final DateTime completedAt;
  final List<VocabularyQuizAttemptAnswer> answers;

  /// A strict local snapshot format. The captured owner is deliberately absent:
  /// storage must bind it to the caller's current account outside this payload.
  Map<String, Object> toJson() {
    _validateAttempt(this);
    return {
      'format_version': formatVersion,
      'event_id': eventId,
      'level': level,
      'completed_at': completedAt.toIso8601String(),
      'answers': [
        for (final answer in answers)
          {
            'item_id': answer.itemId,
            'content_version': answer.contentVersion,
            'choice_ids': List<String>.of(answer.choiceIds),
            'selected_option_id': answer.selectedOptionId,
          },
      ],
    };
  }

  factory VocabularyQuizAttempt.fromJson(Object? value) {
    final map = _quizAttemptObject(value, const {
      'format_version',
      'event_id',
      'level',
      'completed_at',
      'answers',
    });
    if (map['format_version'] != formatVersion) {
      throw const FormatException('Unsupported vocabulary quiz attempt format');
    }
    final eventId = map['event_id'];
    final level = map['level'];
    final completedAt = _quizAttemptUtc(map['completed_at']);
    final rawAnswers = map['answers'];
    if (eventId is! String || level is! String || rawAnswers is! List) {
      throw const FormatException('Invalid vocabulary quiz attempt');
    }
    final answers = <VocabularyQuizAttemptAnswer>[];
    for (final raw in rawAnswers) {
      final answer = _quizAttemptObject(raw, const {
        'item_id',
        'content_version',
        'choice_ids',
        'selected_option_id',
      });
      final itemId = answer['item_id'];
      final contentVersion = answer['content_version'];
      final rawChoices = answer['choice_ids'];
      final selectedOptionId = answer['selected_option_id'];
      if (itemId is! String ||
          contentVersion is! int ||
          rawChoices is! List ||
          rawChoices.any((choice) => choice is! String) ||
          selectedOptionId is! String) {
        throw const FormatException('Invalid vocabulary quiz answer');
      }
      answers.add(
        VocabularyQuizAttemptAnswer(
          itemId: itemId,
          contentVersion: contentVersion,
          choiceIds: rawChoices.cast<String>(),
          selectedOptionId: selectedOptionId,
        ),
      );
    }
    final attempt = VocabularyQuizAttempt(
      eventId: eventId,
      level: level,
      completedAt: completedAt,
      answers: answers,
    );
    _validateAttempt(attempt);
    return attempt;
  }

  /// Builds a complete immutable snapshot; it does not persist or submit it.
  factory VocabularyQuizAttempt.fromSession({
    required String eventId,
    required DateTime completedAt,
    required VocabularyQuizSession session,
  }) {
    if (!session.isComplete ||
        session.answers.length != session.round.questions.length) {
      throw const FormatException('Incomplete vocabulary quiz attempt');
    }
    final answers = <VocabularyQuizAttemptAnswer>[];
    for (final question in session.round.questions) {
      final answer = session.answers[question.questionId];
      if (answer == null) {
        throw const FormatException('Incomplete vocabulary quiz attempt');
      }
      answers.add(
        VocabularyQuizAttemptAnswer(
          itemId: question.sourceId,
          contentVersion: question.contentVersion,
          choiceIds: question.options.map((option) => option.id).toList(),
          selectedOptionId: answer.optionId,
        ),
      );
    }
    final attempt = VocabularyQuizAttempt(
      eventId: eventId,
      level: session.round.level,
      completedAt: completedAt,
      answers: answers,
    );
    _validateAttempt(attempt);
    return attempt;
  }
}

/// Owner scope supplied by the captured ready-session repository, not a wire
/// field and never a learner-entered identity.
final class OwnedVocabularyQuizAttempt {
  const OwnedVocabularyQuizAttempt({
    required this.ownerId,
    required this.attempt,
  });

  final String ownerId;
  final VocabularyQuizAttempt attempt;
}

/// Transparent local recall milestone, not certified mastery or SRS state.
final class QuizRecallEvidence {
  const QuizRecallEvidence.empty()
    : countedCorrect = 0,
      lastCountedAt = null,
      lastObservedAt = null;

  const QuizRecallEvidence._(
    this.countedCorrect,
    this.lastCountedAt,
    this.lastObservedAt,
  );

  static const ruleVersion = 'nd-quiz-recall-1';
  static const requiredCorrect = 3;
  static const minimumGap = Duration(hours: 24);

  final int countedCorrect;
  final DateTime? lastCountedAt;
  final DateTime? lastObservedAt;

  bool get milestoneReached => countedCorrect == requiredCorrect;

  QuizRecallEvidence observe({
    required bool correct,
    required DateTime completedAt,
  }) {
    final previous = lastObservedAt;
    if (!completedAt.isUtc ||
        (previous != null && completedAt.isBefore(previous))) {
      throw const FormatException('Invalid quiz recall observation time');
    }
    if (!correct) {
      return QuizRecallEvidence._(0, null, completedAt);
    }
    final countedAt = lastCountedAt;
    if (countedAt != null && completedAt.difference(countedAt) < minimumGap) {
      return QuizRecallEvidence._(countedCorrect, countedAt, completedAt);
    }
    return QuizRecallEvidence._(
      countedCorrect < requiredCorrect ? countedCorrect + 1 : requiredCorrect,
      completedAt,
      completedAt,
    );
  }
}

final class VocabularyQuizItemProgress {
  const VocabularyQuizItemProgress({
    required this.question,
    required this.answerCount,
    required this.incorrectCount,
    required this.lastAnswerCorrect,
    required this.lastCompletedAt,
    this.recallEvidence = const QuizRecallEvidence.empty(),
  });

  final VocabularyQuizQuestion question;
  final int answerCount;
  final int incorrectCount;
  final bool lastAnswerCorrect;
  final DateTime lastCompletedAt;
  final QuizRecallEvidence recallEvidence;

  String get itemId => question.sourceId;
}

final class VocabularyQuizProgress {
  VocabularyQuizProgress._({
    required this.attemptCount,
    required this.answerCount,
    required this.correctCount,
    required this.eligibleCurrentItemCount,
    required List<VocabularyQuizItemProgress> items,
    required List<VocabularyQuizItemProgress> needsReview,
  }) : items = List.unmodifiable(items),
       needsReview = List.unmodifiable(needsReview);

  final int attemptCount;
  final int answerCount;
  final int correctCount;
  final int eligibleCurrentItemCount;
  final List<VocabularyQuizItemProgress> items;
  final List<VocabularyQuizItemProgress> needsReview;

  int get practicedCurrentItemCount => items.length;

  int get unpracticedCurrentItemCount =>
      eligibleCurrentItemCount - practicedCurrentItemCount;

  int get latestCorrectCurrentItemCount =>
      practicedCurrentItemCount - needsReview.length;

  /// A local spaced-recall milestone only; never certified mastery.
  int get recallMilestoneCurrentItemCount =>
      items.where((item) => item.recallEvidence.milestoneReached).length;
}

final RegExp _uuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

void _validateUuid(String value) {
  if (!_uuidPattern.hasMatch(value)) {
    throw const FormatException('Invalid quiz identity');
  }
}

void _validateAttempt(VocabularyQuizAttempt attempt) {
  _validateUuid(attempt.eventId);
  if ((attempt.level != 'N5' && attempt.level != 'N4') ||
      !attempt.completedAt.isUtc ||
      attempt.completedAt.year < 2000 ||
      attempt.completedAt.year > 2100 ||
      attempt.answers.isEmpty ||
      attempt.answers.length > VocabularyQuizBuilder.maxQuestionsPerRound) {
    throw const FormatException('Invalid vocabulary quiz attempt');
  }
  final seenItems = <String>{};
  for (final answer in attempt.answers) {
    final serverCorrectOptionId = answer.serverCorrectOptionId;
    final serverIsCorrect = answer.serverIsCorrect;
    if (answer.itemId.trim().isEmpty ||
        answer.itemId != answer.itemId.trim() ||
        answer.itemId.length > 128 ||
        answer.contentVersion < 1 ||
        answer.choiceIds.length != VocabularyQuizBuilder.optionCount ||
        !seenItems.add(answer.itemId) ||
        answer.choiceIds.any(
          (choiceId) =>
              choiceId.trim().isEmpty ||
              choiceId != choiceId.trim() ||
              choiceId.length > 128,
        ) ||
        answer.choiceIds.toSet().length != answer.choiceIds.length ||
        !answer.choiceIds.contains(answer.selectedOptionId) ||
        ((serverCorrectOptionId == null) != (serverIsCorrect == null)) ||
        (serverCorrectOptionId != null &&
            (!answer.choiceIds.contains(serverCorrectOptionId) ||
                serverIsCorrect !=
                    (answer.selectedOptionId == serverCorrectOptionId)))) {
      throw const FormatException('Invalid vocabulary quiz answer');
    }
  }
}

Map<String, Object?> _quizAttemptObject(Object? value, Set<String> fields) {
  if (value is! Map) {
    throw const FormatException('Invalid vocabulary quiz attempt fields');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw const FormatException('Invalid vocabulary quiz attempt fields');
    }
    result[entry.key as String] = entry.value;
  }
  if (result.length != fields.length || !fields.every(result.containsKey)) {
    throw const FormatException('Invalid vocabulary quiz attempt fields');
  }
  return result;
}

DateTime _quizAttemptUtc(Object? value) {
  if (value is! String) {
    throw const FormatException('Invalid vocabulary quiz completion time');
  }
  try {
    final parsed = DateTime.parse(value);
    if (!parsed.isUtc || parsed.toIso8601String() != value) {
      throw const FormatException('Invalid vocabulary quiz completion time');
    }
    return parsed;
  } on FormatException {
    throw const FormatException('Invalid vocabulary quiz completion time');
  }
}

void _validateCurrentQuestion(String level, VocabularyQuizQuestion question) {
  final expectedId = '$level:${question.sourceId}:v${question.contentVersion}';
  final choiceIds = question.options.map((option) => option.id).toList();
  if (question.sourceId.trim().isEmpty ||
      question.sourceId != question.sourceId.trim() ||
      question.contentVersion < 1 ||
      question.questionId != expectedId ||
      question.options.length != VocabularyQuizBuilder.optionCount ||
      question.correctOptionIndex < 0 ||
      question.correctOptionIndex >= question.options.length ||
      choiceIds.any((choiceId) => choiceId.trim().isEmpty) ||
      choiceIds.toSet().length != choiceIds.length ||
      choiceIds[question.correctOptionIndex] != question.correctOptionId) {
    throw const FormatException('Invalid current vocabulary question');
  }
}

bool _sameChoiceIds(List<String> reported, List<VocabularyQuizOption> current) {
  if (reported.length != current.length) return false;
  for (var index = 0; index < reported.length; index++) {
    if (reported[index] != current[index].id) return false;
  }
  return true;
}

bool _sameAttempt(VocabularyQuizAttempt left, VocabularyQuizAttempt right) {
  if (left.eventId != right.eventId ||
      left.level != right.level ||
      !left.completedAt.isAtSameMomentAs(right.completedAt) ||
      left.answers.length != right.answers.length) {
    return false;
  }
  for (var index = 0; index < left.answers.length; index++) {
    final a = left.answers[index];
    final b = right.answers[index];
    if (a.itemId != b.itemId ||
        a.contentVersion != b.contentVersion ||
        a.selectedOptionId != b.selectedOptionId ||
        a.serverCorrectOptionId != b.serverCorrectOptionId ||
        a.serverIsCorrect != b.serverIsCorrect ||
        a.choiceIds.length != b.choiceIds.length) {
      return false;
    }
    for (var choice = 0; choice < a.choiceIds.length; choice++) {
      if (a.choiceIds[choice] != b.choiceIds[choice]) return false;
    }
  }
  return true;
}

int _compareAttempts(VocabularyQuizAttempt left, VocabularyQuizAttempt right) {
  final time = left.completedAt.compareTo(right.completedAt);
  return time == 0 ? left.eventId.compareTo(right.eventId) : time;
}

/// Projects owner-bound attempt snapshots onto the current immutable question
/// set. The caller must pass the owner from its captured ready session.
VocabularyQuizProgress deriveVocabularyQuizProgress({
  required String ownerId,
  required String level,
  required Iterable<VocabularyQuizQuestion> currentQuestions,
  required Iterable<OwnedVocabularyQuizAttempt> history,
}) {
  _validateUuid(ownerId);
  if (level != 'N5' && level != 'N4') {
    throw const FormatException('Unsupported JLPT level');
  }

  final questions = List<VocabularyQuizQuestion>.of(currentQuestions);
  if (questions.length > VocabularyQuizBuilder.maxSourceEntries) {
    throw const FormatException('Vocabulary source is too large');
  }
  final current = <String, VocabularyQuizQuestion>{};
  for (final question in questions) {
    _validateCurrentQuestion(level, question);
    if (current.containsKey(question.sourceId)) {
      throw const FormatException('Duplicate current vocabulary identity');
    }
    current[question.sourceId] = question;
  }

  final records = List<OwnedVocabularyQuizAttempt>.of(history);
  if (records.length > 10000) {
    throw const FormatException('Vocabulary quiz history is too large');
  }
  final unique = <String, VocabularyQuizAttempt>{};
  for (final record in records) {
    _validateUuid(record.ownerId);
    if (record.ownerId != ownerId) {
      throw const FormatException('Invalid owner quiz history');
    }
    _validateAttempt(record.attempt);
    final existing = unique[record.attempt.eventId];
    if (existing != null && !_sameAttempt(existing, record.attempt)) {
      throw const VocabularyQuizHistoryConflict();
    }
    unique[record.attempt.eventId] = record.attempt;
  }

  final events =
      unique.values.where((attempt) => attempt.level == level).toList()
        ..sort(_compareAttempts);
  final progressByItem = <String, VocabularyQuizItemProgress>{};
  var answerCount = 0;
  var correctCount = 0;

  for (final event in events) {
    for (final answer in event.answers) {
      final question = current[answer.itemId];
      if (question == null ||
          question.contentVersion != answer.contentVersion ||
          !_sameChoiceIds(answer.choiceIds, question.options) ||
          (answer.serverCorrectOptionId != null &&
              answer.serverCorrectOptionId != question.correctOptionId)) {
        continue;
      }

      final correct =
          answer.serverIsCorrect ??
          answer.selectedOptionId == question.correctOptionId;
      final previous = progressByItem[answer.itemId];
      final evidence =
          (previous?.recallEvidence ?? const QuizRecallEvidence.empty())
              .observe(correct: correct, completedAt: event.completedAt);
      answerCount++;
      if (correct) correctCount++;
      progressByItem[answer.itemId] = VocabularyQuizItemProgress(
        question: question,
        answerCount: (previous?.answerCount ?? 0) + 1,
        incorrectCount: (previous?.incorrectCount ?? 0) + (correct ? 0 : 1),
        lastAnswerCorrect: correct,
        lastCompletedAt: event.completedAt,
        recallEvidence: evidence,
      );
    }
  }

  final items = <VocabularyQuizItemProgress>[];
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

  return VocabularyQuizProgress._(
    attemptCount: events.length,
    answerCount: answerCount,
    correctCount: correctCount,
    eligibleCurrentItemCount: questions.length,
    items: items,
    needsReview: needsReview,
  );
}
Formatted 1 file (1 changed) in 0.36 seconds.
