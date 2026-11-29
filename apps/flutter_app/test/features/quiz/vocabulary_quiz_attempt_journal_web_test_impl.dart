import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal_web.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz_progress.dart';

const _ownerA = '11111111-1111-4111-8111-111111111111';
const _ownerB = '22222222-2222-4222-8222-222222222222';

const _entries = [
  VocabularyQuizEntry(
    id: '00000000-0000-4000-8000-000000000001',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '私',
    reading: 'わたし',
    meaningVi: 'tôi',
    isActive: true,
  ),
  VocabularyQuizEntry(
    id: '00000000-0000-4000-8000-000000000002',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '学生',
    reading: 'がくせい',
    meaningVi: 'học sinh',
    isActive: true,
  ),
  VocabularyQuizEntry(
    id: '00000000-0000-4000-8000-000000000003',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '先生',
    reading: 'せんせい',
    meaningVi: 'giáo viên',
    isActive: true,
  ),
  VocabularyQuizEntry(
    id: '00000000-0000-4000-8000-000000000004',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '友達',
    reading: 'ともだち',
    meaningVi: 'bạn bè',
    isActive: true,
  ),
];

VocabularyQuizAttempt _attempt({int event = 1, int selectedIndex = 0}) {
  final question = const VocabularyQuizBuilder()
      .build(level: 'N5', entries: _entries)
      .questions
      .first;
  return VocabularyQuizAttempt(
    eventId: '40000000-0000-4000-8000-${event.toString().padLeft(12, '0')}',
    level: 'N5',
    completedAt: DateTime.utc(2026, 11, 29, 5, event),
    answers: [
      VocabularyQuizAttemptAnswer(
        itemId: question.sourceId,
        contentVersion: question.contentVersion,
        choiceIds: question.options.map((option) => option.id).toList(),
        selectedOptionId: question.options[selectedIndex].id,
      ),
    ],
  );
}

void runWebJournalTests() {
  late String databaseName;

  setUp(() {
    databaseName =
        'nd-quiz-journal-test-${DateTime.now().microsecondsSinceEpoch}';
  });

  test(
    'IndexedDB survives close/reopen and isolates account partitions',
    () async {
      final first = TransactionalVocabularyQuizAttemptJournal(
        createIndexedDbQuizJournalTransactions(databaseName: databaseName),
      );
      final attempt = _attempt();
      await first.enqueue(_ownerA, attempt);
      await first.close();

      final reopened = TransactionalVocabularyQuizAttemptJournal(
        createIndexedDbQuizJournalTransactions(databaseName: databaseName),
      );
      expect(await reopened.loadPending(_ownerA), hasLength(1));
      expect(await reopened.loadPending(_ownerB), isEmpty);
      await reopened.close();
    },
  );

  test(
    'IndexedDB readwrite transactions preserve concurrent attempts',
    () async {
      final journal = TransactionalVocabularyQuizAttemptJournal(
        createIndexedDbQuizJournalTransactions(databaseName: databaseName),
      );
      await Future.wait([
        journal.enqueue(_ownerA, _attempt(event: 1)),
        journal.enqueue(_ownerA, _attempt(event: 2)),
      ]);

      expect(await journal.loadPending(_ownerA), hasLength(2));
      await journal.close();
    },
  );

  test(
    'IndexedDB exact replay is idempotent and changed input conflicts',
    () async {
      final journal = TransactionalVocabularyQuizAttemptJournal(
        createIndexedDbQuizJournalTransactions(databaseName: databaseName),
      );
      final attempt = _attempt();
      await journal.enqueue(_ownerA, attempt);
      await journal.enqueue(_ownerA, attempt);
      final changed = _attempt(selectedIndex: 1);
      final changedWithSameId = VocabularyQuizAttempt(
        eventId: attempt.eventId,
        level: attempt.level,
        completedAt: attempt.completedAt,
        answers: changed.answers,
      );

      await expectLater(
        journal.enqueue(_ownerA, changedWithSameId),
        throwsA(
          isA<VocabularyQuizJournalFailure>().having(
            (error) => error.code,
            'code',
            VocabularyQuizJournalError.conflict,
          ),
        ),
      );
      expect(await journal.loadPending(_ownerA), hasLength(1));
      await journal.acknowledge(_ownerA, attempt.eventId);
      expect(await journal.loadPending(_ownerA), isEmpty);
      await journal.close();
    },
  );
}
