enum GrammarQuizBuildStatus { ready, empty, insufficientContent }

final class GrammarQuizExample {
  const GrammarQuizExample({
    required this.sentenceJa,
    required this.readingJa,
    required this.translationVi,
  });

  final String sentenceJa;
  final String readingJa;
  final String translationVi;
}

final class GrammarQuizEntry {
  GrammarQuizEntry({
    required this.id,
    required this.jlptLevel,
    required this.contentVersion,
    required this.title,
    required this.pattern,
    required this.meaningVi,
    required this.explanationVi,
    required List<String> usageNotesVi,
    required List<String> commonMistakes,
    required List<GrammarQuizExample> examples,
    required this.isActive,
  }) : usageNotesVi = List.unmodifiable(usageNotesVi),
       commonMistakes = List.unmodifiable(commonMistakes),
       examples = List.unmodifiable(examples);

  final String id;
  final String jlptLevel;
  final int contentVersion;
  final String title;
  final String pattern;
  final String meaningVi;
  final String explanationVi;
  final List<String> usageNotesVi;
  final List<String> commonMistakes;
  final List<GrammarQuizExample> examples;
  final bool isActive;
}

final class GrammarQuizOption {
  const GrammarQuizOption({required this.id, required this.label});

  /// The ID and pattern both come from an active row in the original export.
  final String id;
  final String label;
}

final class GrammarQuizQuestion {
  GrammarQuizQuestion({
    required this.questionId,
    required this.sourceId,
    required this.contentVersion,
    required this.title,
    required this.pattern,
    required this.meaningVi,
    required this.explanationVi,
    required List<String> usageNotesVi,
    required List<String> commonMistakes,
    required List<GrammarQuizExample> examples,
    required List<GrammarQuizOption> options,
    required this.correctOptionId,
    required this.correctOptionIndex,
  }) : usageNotesVi = List.unmodifiable(usageNotesVi),
       commonMistakes = List.unmodifiable(commonMistakes),
       examples = List.unmodifiable(examples),
       options = List.unmodifiable(options);

  final String questionId;
  final String sourceId;
  final int contentVersion;
  final String title;
  final String pattern;
  final String meaningVi;
  final String explanationVi;
  final List<String> usageNotesVi;
  final List<String> commonMistakes;
  final List<GrammarQuizExample> examples;
  final List<GrammarQuizOption> options;
  final String correctOptionId;
  final int correctOptionIndex;
}

final class GrammarQuizRound {
  GrammarQuizRound({
    required this.level,
    required this.batchIndex,
    required this.status,
    required this.eligibleCount,
    required List<GrammarQuizQuestion> questions,
  }) : questions = List.unmodifiable(questions);

  final String level;
  final int batchIndex;
  final GrammarQuizBuildStatus status;
  final int eligibleCount;
  final List<GrammarQuizQuestion> questions;

  bool get hasNextBatch =>
      status == GrammarQuizBuildStatus.ready &&
      (batchIndex + 1) * GrammarQuizBuilder.maxQuestionsPerRound <
          eligibleCount;
}

/// Deterministic recognition quiz. It never invents a grammar pattern or
/// Vietnamese meaning and has no persistence, SRS or mastery side effect.
final class GrammarQuizBuilder {
  const GrammarQuizBuilder();

  static const maxSourceEntries = 5000;
  static const maxQuestionsPerRound = 10;
  static const optionCount = 4;

  GrammarQuizRound build({
    required String level,
    required List<GrammarQuizEntry> entries,
    int batchIndex = 0,
  }) {
    if (level != 'N5' && level != 'N4') {
      throw const FormatException('Unsupported JLPT level');
    }
    if (entries.length > maxSourceEntries) {
      throw const FormatException('Grammar source is too large');
    }
    if (batchIndex < 0 ||
        batchIndex > maxSourceEntries ~/ maxQuestionsPerRound) {
      throw const FormatException('Invalid grammar quiz batch');
    }

    final seenIds = <String>{};
    final seenPatterns = <String>{};
    final seenMeanings = <String>{};
    final eligible = <GrammarQuizEntry>[];

    for (final entry in entries) {
      final id = entry.id.trim();
      final title = entry.title.trim();
      final pattern = entry.pattern.trim();
      final meaning = entry.meaningVi.trim();
      final explanation = entry.explanationVi.trim();
      if (entry.jlptLevel != level) {
        throw const FormatException('Grammar level does not match');
      }
      if (id.isEmpty ||
          title.isEmpty ||
          pattern.isEmpty ||
          meaning.isEmpty ||
          explanation.isEmpty ||
          entry.contentVersion < 1) {
        throw const FormatException('Invalid grammar identity');
      }
      if (!seenIds.add(id)) {
        throw const FormatException('Duplicate grammar identity');
      }
      if (!entry.isActive) continue;
      if (!seenPatterns.add(pattern) || !seenMeanings.add(meaning)) {
        throw const FormatException('Duplicate active grammar choice');
      }
      eligible.add(entry);
    }

    if (eligible.isEmpty) {
      return GrammarQuizRound(
        level: level,
        batchIndex: batchIndex,
        status: GrammarQuizBuildStatus.empty,
        eligibleCount: 0,
        questions: const [],
      );
    }
    if (eligible.length < optionCount) {
      return GrammarQuizRound(
        level: level,
        batchIndex: batchIndex,
        status: GrammarQuizBuildStatus.insufficientContent,
        eligibleCount: eligible.length,
        questions: const [],
      );
    }

    final start = batchIndex * maxQuestionsPerRound;
    if (start >= eligible.length) {
      return GrammarQuizRound(
        level: level,
        batchIndex: batchIndex,
        status: GrammarQuizBuildStatus.empty,
        eligibleCount: eligible.length,
        questions: const [],
      );
    }
    final end = start + maxQuestionsPerRound < eligible.length
        ? start + maxQuestionsPerRound
        : eligible.length;
    final questions = <GrammarQuizQuestion>[];

    for (var absoluteIndex = start; absoluteIndex < end; absoluteIndex++) {
      final entry = eligible[absoluteIndex];
      final distractors = <GrammarQuizEntry>[];
      for (
        var offset = 1;
        offset < eligible.length + 1 && distractors.length < optionCount - 1;
        offset++
      ) {
        final candidate = eligible[(absoluteIndex + offset) % eligible.length];
        if (candidate.id != entry.id &&
            !distractors.any((item) => item.id == candidate.id)) {
          distractors.add(candidate);
        }
      }
      if (distractors.length != optionCount - 1) {
        throw StateError('Validated grammar choices became inconsistent');
      }

      final correctIndex = absoluteIndex % optionCount;
      var distractorIndex = 0;
      final options = <GrammarQuizOption>[];
      for (var slot = 0; slot < optionCount; slot++) {
        final option = slot == correctIndex
            ? entry
            : distractors[distractorIndex++];
        options.add(
          GrammarQuizOption(id: option.id, label: option.pattern.trim()),
        );
      }

      questions.add(
        GrammarQuizQuestion(
          questionId:
              '$level:${entry.id}:v${entry.contentVersion}',
          sourceId: entry.id,
          contentVersion: entry.contentVersion,
          title: entry.title.trim(),
          pattern: entry.pattern.trim(),
          meaningVi: entry.meaningVi.trim(),
          explanationVi: entry.explanationVi.trim(),
          usageNotesVi: entry.usageNotesVi,
          commonMistakes: entry.commonMistakes,
          examples: entry.examples,
          options: options,
          correctOptionId: entry.id,
          correctOptionIndex: correctIndex,
        ),
      );
    }

    return GrammarQuizRound(
      level: level,
      batchIndex: batchIndex,
      status: GrammarQuizBuildStatus.ready,
      eligibleCount: eligible.length,
      questions: questions,
    );
  }
}

final class GrammarQuizAnswer {
  const GrammarQuizAnswer({
    required this.questionId,
    required this.optionId,
    required this.isCorrect,
  });

  final String questionId;
  final String optionId;
  final bool isCorrect;
}

/// Immutable in-memory round state. Route exit/reload discards this local
/// practice result; it is not submitted as a saved attempt.
final class GrammarQuizSession {
  GrammarQuizSession(GrammarQuizRound round) : this._(round, 0, const {});

  GrammarQuizSession._(
    this.round,
    this.currentIndex,
    Map<String, GrammarQuizAnswer> answers,
  ) : answers = Map.unmodifiable(answers);

  final GrammarQuizRound round;
  final int currentIndex;
  final Map<String, GrammarQuizAnswer> answers;

  GrammarQuizQuestion? get currentQuestion =>
      currentIndex >= 0 && currentIndex < round.questions.length
      ? round.questions[currentIndex]
      : null;

  bool get isComplete =>
      round.questions.isNotEmpty && currentIndex >= round.questions.length;

  int get correctCount =>
      answers.values.where((answer) => answer.isCorrect).length;

  GrammarQuizSession answer({
    required String questionId,
    required String optionId,
  }) {
    final question = currentQuestion;
    if (question == null ||
        question.questionId != questionId ||
        answers.containsKey(questionId) ||
        !question.options.any((option) => option.id == optionId)) {
      return this;
    }
    final nextAnswers = Map<String, GrammarQuizAnswer>.of(answers)
      ..[questionId] = GrammarQuizAnswer(
        questionId: questionId,
        optionId: optionId,
        isCorrect: optionId == question.correctOptionId,
      );
    return GrammarQuizSession._(round, currentIndex, nextAnswers);
  }

  GrammarQuizSession next(String questionId) {
    final question = currentQuestion;
    if (question == null ||
        question.questionId != questionId ||
        !answers.containsKey(questionId)) {
      return this;
    }
    return GrammarQuizSession._(round, currentIndex + 1, answers);
  }
}
