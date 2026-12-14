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
  const GrammarQuizOption({
    required this.id,
    required this.label,
    required this.contentVersion,
  });

  /// The ID, pattern and version all come from an active original row.
  final String id;
  final String label;
  final int contentVersion;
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
          GrammarQuizOption(
            id: option.id,
            label: option.pattern.trim(),
            contentVersion: option.contentVersion,
          ),
        );
      }

      questions.add(
        GrammarQuizQuestion(
          questionId: '$level:${entry.id}:v${entry.contentVersion}',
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

/// Immutable, owner-free request snapshot for one completed grammar quiz round.
/// It is not persisted or submitted by the current local-only grammar screen.
final class GrammarQuizAttemptAnswer {
  GrammarQuizAttemptAnswer({
    required this.itemId,
    required this.contentVersion,
    required List<String> choiceIds,
    required List<int> choiceVersions,
    required this.selectedOptionId,
  }) : choiceIds = List.unmodifiable(choiceIds),
       choiceVersions = List.unmodifiable(choiceVersions);

  final String itemId;
  final int contentVersion;
  final List<String> choiceIds;
  final List<int> choiceVersions;
  final String selectedOptionId;

  Map<String, Object> toJson() => {
    'item_id': itemId,
    'content_version': contentVersion,
    'choice_ids': List<String>.of(choiceIds),
    'choice_versions': List<int>.of(choiceVersions),
    'selected_option_id': selectedOptionId,
  };
}

final class GrammarQuizAttempt {
  static const formatVersion = 'nd-grammar-quiz-attempt-1';

  GrammarQuizAttempt({
    required this.eventId,
    required this.level,
    required this.completedAt,
    required List<GrammarQuizAttemptAnswer> answers,
  }) : answers = List.unmodifiable(answers);

  final String eventId;
  final String level;
  final DateTime completedAt;
  final List<GrammarQuizAttemptAnswer> answers;

  /// No owner, score or correctness flag is serialized; the server derives them.
  Map<String, Object> toJson() {
    _validateGrammarAttempt(this);
    return {
      'format_version': formatVersion,
      'event_id': eventId,
      'level': level,
      'completed_at': completedAt.toIso8601String(),
      'answers': [for (final answer in answers) answer.toJson()],
    };
  }

  factory GrammarQuizAttempt.fromJson(Object? value) {
    final map = _grammarAttemptObject(value, const {
      'format_version',
      'event_id',
      'level',
      'completed_at',
      'answers',
    });
    if (map['format_version'] != formatVersion) {
      throw const FormatException('Unsupported grammar quiz attempt format');
    }
    final eventId = map['event_id'];
    final level = map['level'];
    final completedAt = _grammarAttemptUtc(map['completed_at']);
    final rawAnswers = map['answers'];
    if (eventId is! String || level is! String || rawAnswers is! List) {
      throw const FormatException('Invalid grammar quiz attempt');
    }
    final answers = <GrammarQuizAttemptAnswer>[];
    for (final raw in rawAnswers) {
      final answer = _grammarAttemptObject(raw, const {
        'item_id',
        'content_version',
        'choice_ids',
        'choice_versions',
        'selected_option_id',
      });
      final itemId = answer['item_id'];
      final contentVersion = answer['content_version'];
      final rawChoiceIds = answer['choice_ids'];
      final rawChoiceVersions = answer['choice_versions'];
      final selectedOptionId = answer['selected_option_id'];
      if (itemId is! String ||
          contentVersion is! int ||
          rawChoiceIds is! List ||
          rawChoiceIds.any((choice) => choice is! String) ||
          rawChoiceVersions is! List ||
          rawChoiceVersions.any((version) => version is! int) ||
          selectedOptionId is! String) {
        throw const FormatException('Invalid grammar quiz answer');
      }
      answers.add(
        GrammarQuizAttemptAnswer(
          itemId: itemId,
          contentVersion: contentVersion,
          choiceIds: rawChoiceIds.cast<String>(),
          choiceVersions: rawChoiceVersions.cast<int>(),
          selectedOptionId: selectedOptionId,
        ),
      );
    }
    final attempt = GrammarQuizAttempt(
      eventId: eventId,
      level: level,
      completedAt: completedAt,
      answers: answers,
    );
    _validateGrammarAttempt(attempt);
    return attempt;
  }

  factory GrammarQuizAttempt.fromSession({
    required String eventId,
    required DateTime completedAt,
    required GrammarQuizSession session,
  }) {
    if (!session.isComplete ||
        session.answers.length != session.round.questions.length) {
      throw const FormatException('Incomplete grammar quiz attempt');
    }
    final answers = <GrammarQuizAttemptAnswer>[];
    for (final question in session.round.questions) {
      final answer = session.answers[question.questionId];
      if (answer == null ||
          answer.questionId != question.questionId ||
          !question.options.any((option) => option.id == answer.optionId)) {
        throw const FormatException('Incomplete grammar quiz attempt');
      }
      answers.add(
        GrammarQuizAttemptAnswer(
          itemId: question.sourceId,
          contentVersion: question.contentVersion,
          choiceIds: question.options.map((option) => option.id).toList(),
          choiceVersions: question.options
              .map((option) => option.contentVersion)
              .toList(),
          selectedOptionId: answer.optionId,
        ),
      );
    }
    final attempt = GrammarQuizAttempt(
      eventId: eventId,
      level: session.round.level,
      completedAt: completedAt,
      answers: answers,
    );
    _validateGrammarAttempt(attempt);
    return attempt;
  }
}

final RegExp _grammarAttemptUuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

void _validateGrammarAttempt(GrammarQuizAttempt attempt) {
  if (!_grammarAttemptUuid.hasMatch(attempt.eventId) ||
      (attempt.level != 'N5' && attempt.level != 'N4') ||
      !attempt.completedAt.isUtc ||
      attempt.completedAt.year < 2000 ||
      attempt.completedAt.year > 2100 ||
      attempt.answers.isEmpty ||
      attempt.answers.length > GrammarQuizBuilder.maxQuestionsPerRound) {
    throw const FormatException('Invalid grammar quiz attempt');
  }
  final seenItems = <String>{};
  for (final answer in attempt.answers) {
    if (!_grammarAttemptUuid.hasMatch(answer.itemId) ||
        answer.contentVersion < 1 ||
        !seenItems.add(answer.itemId) ||
        answer.choiceIds.length != GrammarQuizBuilder.optionCount ||
        answer.choiceVersions.length != GrammarQuizBuilder.optionCount ||
        answer.choiceIds.any((id) => !_grammarAttemptUuid.hasMatch(id)) ||
        answer.choiceIds.toSet().length != answer.choiceIds.length ||
        answer.choiceVersions.any((version) => version < 1) ||
        !answer.choiceIds.contains(answer.selectedOptionId)) {
      throw const FormatException('Invalid grammar quiz answer');
    }
    final targetIndex = answer.choiceIds.indexOf(answer.itemId);
    if (targetIndex < 0 ||
        answer.choiceVersions[targetIndex] != answer.contentVersion) {
      throw const FormatException('Invalid grammar quiz target snapshot');
    }
  }
}

Map<String, Object?> _grammarAttemptObject(Object? value, Set<String> fields) {
  if (value is! Map) throw const FormatException('Invalid grammar quiz fields');
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw const FormatException('Invalid grammar quiz fields');
    }
    result[entry.key as String] = entry.value;
  }
  if (result.length != fields.length || !fields.every(result.containsKey)) {
    throw const FormatException('Invalid grammar quiz fields');
  }
  return result;
}

DateTime _grammarAttemptUtc(Object? value) {
  if (value is! String) {
    throw const FormatException('Invalid grammar quiz completion time');
  }
  try {
    final parsed = DateTime.parse(value);
    if (!parsed.isUtc || parsed.toIso8601String() != value) {
      throw const FormatException('Invalid grammar quiz completion time');
    }
    return parsed;
  } on FormatException {
    throw const FormatException('Invalid grammar quiz completion time');
  }
}
