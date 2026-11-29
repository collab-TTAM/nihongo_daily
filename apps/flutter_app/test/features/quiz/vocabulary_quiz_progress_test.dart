import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz_progress.dart';

const _owner = '11111111-1111-4111-8111-111111111111';
const _otherOwner = '22222222-2222-4222-8222-222222222222';

const _expressions = ['私', '学生', '先生', '友達'];
const _readings = ['わたし', 'がくせい', 'せんせい', 'ともだち'];

List<VocabularyQuizEntry> _entries() => List.generate(
  _expressions.length,
  (index) => VocabularyQuizEntry(
    id: 'source-$index',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: _expressions[index],
    reading: _readings[index],
    meaningVi: 'nghĩa $index',
    isActive: true,
  ),
);

VocabularyQuizRound _round() =>
    const VocabularyQuizBuilder().build(level: 'N5', entries: _entries());

String _eventId(int index) =>
    '00000000-0000-4000-8000-${index.toString().padLeft(12, '0')}';

String _wrongOption(VocabularyQuizQuestion question) => question.options
    .firstWhere((option) => option.id != question.correctOptionId)
    .id;

VocabularyQuizAttempt _attempt({
  required VocabularyQuizRound round,
  required int event,
  required DateTime completedAt,
  Set<String>? answerItemIds,
  Map<String, String>? selectedByItem,
  Map<String, int>? versions,
  Map<String, List<String>>? choiceIdsByItem,
}) {
  final answers = round.questions
      .where(
        (question) =>
            answerItemIds == null || answerItemIds.contains(question.sourceId),
      )
      .map(
        (question) => VocabularyQuizAttemptAnswer(
          itemId: question.sourceId,
          contentVersion:
              versions?[question.sourceId] ?? question.contentVersion,
          choiceIds:
              choiceIdsByItem?[question.sourceId] ??
              question.options.map((option) => option.id).toList(),
          selectedOptionId:
              selectedByItem?[question.sourceId] ?? question.correctOptionId,
        ),
      )
      .toList();
  return VocabularyQuizAttempt(
    eventId: _eventId(event),
    level: round.level,
    completedAt: completedAt,
    answers: answers,
  );
}

OwnedVocabularyQuizAttempt _owned(
  VocabularyQuizAttempt attempt, {
  String ownerId = _owner,
}) => OwnedVocabularyQuizAttempt(ownerId: ownerId, attempt: attempt);

VocabularyQuizProgress _derive(
  VocabularyQuizRound round, {
  Iterable<OwnedVocabularyQuizAttempt> history = const [],
  String ownerId = _owner,
}) => deriveVocabularyQuizProgress(
  ownerId: ownerId,
  level: round.level,
  currentQuestions: round.questions,
  history: history,
);

VocabularyQuizSession _completedSession(VocabularyQuizRound round) {
  var session = VocabularyQuizSession(round);
  for (final question in round.questions) {
    session = session.answer(
      questionId: question.questionId,
      optionId: question.correctOptionId,
    );
    session = session.next(question.questionId);
  }
  return session;
}

void main() {
  final round = _round();
  final first = round.questions.first;
  final start = DateTime.utc(2026, 11, 1, 8);

  test(
    'attempt factory captures immutable choices only after complete round',
    () {
      final session = _completedSession(round);
      final attempt = VocabularyQuizAttempt.fromSession(
        eventId: _eventId(1),
        completedAt: start,
        session: session,
      );

      expect(attempt.answers, hasLength(round.questions.length));
      expect(attempt.answers.first.itemId, first.sourceId);
      expect(attempt.answers.first.contentVersion, first.contentVersion);
      expect(attempt.answers.first.choiceIds, [
        for (final option in first.options) option.id,
      ]);
      expect(attempt.answers.first.selectedOptionId, first.correctOptionId);
      expect(() => attempt.answers.clear(), throwsUnsupportedError);
      expect(
        () => attempt.answers.first.choiceIds.clear(),
        throwsUnsupportedError,
      );
      expect(
        () => VocabularyQuizAttempt.fromSession(
          eventId: _eventId(2),
          completedAt: start,
          session: VocabularyQuizSession(round),
        ),
        throwsFormatException,
      );
    },
  );

  test('empty history keeps every current item unpracticed', () {
    final progress = _derive(round);

    expect(progress.attemptCount, 0);
    expect(progress.answerCount, 0);
    expect(progress.correctCount, 0);
    expect(progress.eligibleCurrentItemCount, round.questions.length);
    expect(progress.practicedCurrentItemCount, 0);
    expect(progress.unpracticedCurrentItemCount, round.questions.length);
    expect(progress.latestCorrectCurrentItemCount, 0);
    expect(progress.recallMilestoneCurrentItemCount, 0);
    expect(progress.needsReview, isEmpty);
  });

  test(
    'deduplicates exact owner-bound event replay and rejects conflicting reuse',
    () {
      final wrong = _attempt(
        round: round,
        event: 3,
        completedAt: start,
        answerItemIds: {first.sourceId},
        selectedByItem: {first.sourceId: _wrongOption(first)},
      );
      final replayed = _derive(round, history: [_owned(wrong), _owned(wrong)]);

      expect(replayed.attemptCount, 1);
      expect(replayed.answerCount, 1);
      expect(replayed.items.single.incorrectCount, 1);
      expect(replayed.needsReview.single.itemId, first.sourceId);

      final conflicting = _attempt(
        round: round,
        event: 3,
        completedAt: start,
        answerItemIds: {first.sourceId},
      );
      expect(
        () => _derive(round, history: [_owned(wrong), _owned(conflicting)]),
        throwsA(isA<VocabularyQuizHistoryConflict>()),
      );
    },
  );

  test('rejects cross-owner history before publishing any projection', () {
    final attempt = _attempt(round: round, event: 4, completedAt: start);

    expect(
      () => _derive(round, history: [_owned(attempt, ownerId: _otherOwner)]),
      throwsFormatException,
    );
    expect(() => _derive(round, ownerId: 'not-a-uuid'), throwsFormatException);
  });

  test('ignores historical answers with a stale version or choice order', () {
    final staleVersion = _attempt(
      round: round,
      event: 5,
      completedAt: start,
      answerItemIds: {first.sourceId},
      versions: {first.sourceId: first.contentVersion + 1},
    );
    final reversedChoices = _attempt(
      round: round,
      event: 6,
      completedAt: start.add(const Duration(hours: 1)),
      answerItemIds: {first.sourceId},
      choiceIdsByItem: {
        first.sourceId: first.options.reversed
            .map((option) => option.id)
            .toList(),
      },
    );
    final progress = _derive(
      round,
      history: [_owned(staleVersion), _owned(reversedChoices)],
    );

    expect(progress.attemptCount, 2);
    expect(progress.answerCount, 0);
    expect(progress.practicedCurrentItemCount, 0);
    expect(progress.unpracticedCurrentItemCount, round.questions.length);
  });

  test(
    'repeated errors remain reviewable until the latest answer is correct',
    () {
      final wrong = _wrongOption(first);
      final progress = _derive(
        round,
        history: [
          _owned(
            _attempt(
              round: round,
              event: 7,
              completedAt: start,
              answerItemIds: {first.sourceId},
              selectedByItem: {first.sourceId: wrong},
            ),
          ),
          _owned(
            _attempt(
              round: round,
              event: 8,
              completedAt: start.add(const Duration(hours: 1)),
              answerItemIds: {first.sourceId},
              selectedByItem: {first.sourceId: wrong},
            ),
          ),
          _owned(
            _attempt(
              round: round,
              event: 9,
              completedAt: start.add(const Duration(hours: 2)),
              answerItemIds: {first.sourceId},
            ),
          ),
        ],
      );

      expect(progress.answerCount, 3);
      expect(progress.correctCount, 1);
      expect(progress.items.single.answerCount, 3);
      expect(progress.items.single.incorrectCount, 2);
      expect(progress.items.single.lastAnswerCorrect, isTrue);
      expect(progress.needsReview, isEmpty);
      expect(progress.items.single.recallEvidence.countedCorrect, 1);
    },
  );

  test('requires spaced correct observations and resets on a wrong answer', () {
    final attempts = [
      for (var index = 0; index < 4; index++)
        _owned(
          _attempt(
            round: round,
            event: 10 + index,
            completedAt: start.add(Duration(hours: [0, 1, 24, 48][index])),
            answerItemIds: {first.sourceId},
          ),
        ),
    ];
    final reached = _derive(round, history: attempts);

    expect(reached.items.single.recallEvidence.countedCorrect, 3);
    expect(reached.items.single.recallEvidence.milestoneReached, isTrue);
    expect(reached.recallMilestoneCurrentItemCount, 1);
    expect(
      reached.items.single.recallEvidence.lastCountedAt,
      start.add(const Duration(hours: 48)),
    );

    final reset = _derive(
      round,
      history: [
        ...attempts,
        _owned(
          _attempt(
            round: round,
            event: 14,
            completedAt: start.add(const Duration(hours: 49)),
            answerItemIds: {first.sourceId},
            selectedByItem: {first.sourceId: _wrongOption(first)},
          ),
        ),
      ],
    );
    expect(reset.items.single.recallEvidence.countedCorrect, 0);
    expect(reset.items.single.recallEvidence.milestoneReached, isFalse);
  });

  test('equal-time observations use event UUID order deterministically', () {
    final wrongFirst = _attempt(
      round: round,
      event: 20,
      completedAt: start,
      answerItemIds: {first.sourceId},
      selectedByItem: {first.sourceId: _wrongOption(first)},
    );
    final correctSecond = _attempt(
      round: round,
      event: 21,
      completedAt: start,
      answerItemIds: {first.sourceId},
    );
    final progress = _derive(
      round,
      history: [_owned(correctSecond), _owned(wrongFirst)],
    );

    expect(progress.items.single.lastAnswerCorrect, isTrue);
    expect(progress.items.single.recallEvidence.countedCorrect, 1);
    expect(progress.needsReview, isEmpty);

    final correctFirst = _attempt(
      round: round,
      event: 22,
      completedAt: start,
      answerItemIds: {first.sourceId},
    );
    final wrongSecond = _attempt(
      round: round,
      event: 23,
      completedAt: start,
      answerItemIds: {first.sourceId},
      selectedByItem: {first.sourceId: _wrongOption(first)},
    );
    final reset = _derive(
      round,
      history: [_owned(wrongSecond), _owned(correctFirst)],
    );
    expect(reset.items.single.lastAnswerCorrect, isFalse);
    expect(reset.items.single.recallEvidence.countedCorrect, 0);
    expect(reset.needsReview.single.itemId, first.sourceId);
  });

  test('rejects malformed event timestamps, duplicate answers and choices', () {
    final nonUtc = VocabularyQuizAttempt(
      eventId: _eventId(30),
      level: 'N5',
      completedAt: DateTime(2026, 11, 1, 8),
      answers: [
        VocabularyQuizAttemptAnswer(
          itemId: first.sourceId,
          contentVersion: first.contentVersion,
          choiceIds: first.options.map((option) => option.id).toList(),
          selectedOptionId: first.correctOptionId,
        ),
      ],
    );
    expect(
      () => _derive(round, history: [_owned(nonUtc)]),
      throwsFormatException,
    );

    for (final outOfRange in [
      DateTime.utc(1999, 12, 31, 23, 59),
      DateTime.utc(2101, 1, 1),
    ]) {
      final attempt = _attempt(
        round: round,
        event: 301,
        completedAt: outOfRange,
        answerItemIds: {first.sourceId},
      );
      expect(
        () => _derive(round, history: [_owned(attempt)]),
        throwsFormatException,
      );
    }

    final invalidIdentity = VocabularyQuizAttempt(
      eventId: 'not-a-uuid',
      level: 'N5',
      completedAt: start,
      answers: [
        VocabularyQuizAttemptAnswer(
          itemId: first.sourceId,
          contentVersion: first.contentVersion,
          choiceIds: first.options.map((option) => option.id).toList(),
          selectedOptionId: first.correctOptionId,
        ),
      ],
    );
    expect(
      () => _derive(round, history: [_owned(invalidIdentity)]),
      throwsFormatException,
    );

    final answer = VocabularyQuizAttemptAnswer(
      itemId: first.sourceId,
      contentVersion: first.contentVersion,
      choiceIds: first.options.map((option) => option.id).toList(),
      selectedOptionId: first.correctOptionId,
    );
    final duplicate = VocabularyQuizAttempt(
      eventId: _eventId(31),
      level: 'N5',
      completedAt: start,
      answers: [answer, answer],
    );
    expect(
      () => _derive(round, history: [_owned(duplicate)]),
      throwsFormatException,
    );

    final invalidChoices = VocabularyQuizAttempt(
      eventId: _eventId(32),
      level: 'N5',
      completedAt: start,
      answers: [
        VocabularyQuizAttemptAnswer(
          itemId: first.sourceId,
          contentVersion: first.contentVersion,
          choiceIds: [first.correctOptionId, first.correctOptionId, 'x', 'y'],
          selectedOptionId: first.correctOptionId,
        ),
      ],
    );
    expect(
      () => _derive(round, history: [_owned(invalidChoices)]),
      throwsFormatException,
    );
  });

  test(
    'counts only the current content key and keeps result lists immutable',
    () {
      final correct = _attempt(
        round: round,
        event: 40,
        completedAt: start,
        answerItemIds: {first.sourceId},
      );
      final progress = _derive(round, history: [_owned(correct)]);

      expect(progress.correctCount, 1);
      expect(progress.practicedCurrentItemCount, 1);
      expect(progress.unpracticedCurrentItemCount, round.questions.length - 1);
      expect(() => progress.items.clear(), throwsUnsupportedError);
      expect(() => progress.needsReview.clear(), throwsUnsupportedError);
    },
  );

  test('attempt codec round-trips a complete owner-free snapshot', () {
    final attempt = VocabularyQuizAttempt.fromSession(
      eventId: _eventId(40),
      completedAt: start,
      session: _completedSession(round),
    );
    final encoded = attempt.toJson();
    expect(encoded['format_version'], VocabularyQuizAttempt.formatVersion);
    expect(encoded.containsKey('owner_id'), isFalse);

    final restored = VocabularyQuizAttempt.fromJson(encoded);
    expect(restored.toJson(), encoded);
    expect(restored.answers, hasLength(round.questions.length));
    expect(restored.answers.first.choiceIds, attempt.answers.first.choiceIds);
    expect(() => restored.answers.clear(), throwsUnsupportedError);
  });

  test('attempt codec rejects unknown, missing and unsupported fields', () {
    final encoded = VocabularyQuizAttempt.fromSession(
      eventId: _eventId(41),
      completedAt: start,
      session: _completedSession(round),
    ).toJson();

    expect(
      () => VocabularyQuizAttempt.fromJson({...encoded, 'owner_id': _owner}),
      throwsFormatException,
    );
    final missing = Map<String, Object>.of(encoded)..remove('level');
    expect(
      () => VocabularyQuizAttempt.fromJson(missing),
      throwsFormatException,
    );
    final unsupported = Map<String, Object>.of(encoded)
      ..['format_version'] = 'nd-quiz-attempt-2';
    expect(
      () => VocabularyQuizAttempt.fromJson(unsupported),
      throwsFormatException,
    );
  });

  test('attempt codec requires canonical UTC and valid ordered choices', () {
    final encoded = VocabularyQuizAttempt.fromSession(
      eventId: _eventId(42),
      completedAt: start,
      session: _completedSession(round),
    ).toJson();
    final first = Map<String, Object>.from(
      (encoded['answers'] as List).first as Map,
    );

    final nonCanonicalTime = Map<String, Object>.of(encoded)
      ..['completed_at'] = '2026-11-01T08:00:00+00:00';
    expect(
      () => VocabularyQuizAttempt.fromJson(nonCanonicalTime),
      throwsFormatException,
    );

    final invalidSelection = Map<String, Object>.of(first)
      ..['selected_option_id'] = 'not-a-captured-choice';
    final invalidAnswer = Map<String, Object>.of(encoded)
      ..['answers'] = [invalidSelection];
    expect(
      () => VocabularyQuizAttempt.fromJson(invalidAnswer),
      throwsFormatException,
    );

    final choices = List<String>.from(first['choice_ids'] as List);
    choices[1] = choices[0];
    final duplicateChoices = Map<String, Object>.of(first)
      ..['choice_ids'] = choices;
    final duplicateAnswer = Map<String, Object>.of(encoded)
      ..['answers'] = [duplicateChoices];
    expect(
      () => VocabularyQuizAttempt.fromJson(duplicateAnswer),
      throwsFormatException,
    );
  });

  test('attempt codec rejects snapshots larger than one quiz round', () {
    final encoded = VocabularyQuizAttempt.fromSession(
      eventId: _eventId(43),
      completedAt: start,
      session: _completedSession(round),
    ).toJson();
    final first = Map<String, Object>.from(
      (encoded['answers'] as List).first as Map,
    );
    final oversized = [
      for (var index = 0; index < 11; index++)
        {...first, 'item_id': 'source-$index'},
    ];
    final invalid = Map<String, Object>.of(encoded)..['answers'] = oversized;
    expect(
      () => VocabularyQuizAttempt.fromJson(invalid),
      throwsFormatException,
    );
  });
}
