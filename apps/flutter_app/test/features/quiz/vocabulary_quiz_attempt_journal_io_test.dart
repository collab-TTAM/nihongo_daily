import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal_io.dart';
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

VocabularyQuizAttempt _attempt({
  int event = 1,
  int selectedIndex = 0,
  int minute = 0,
}) {
  final question = const VocabularyQuizBuilder()
      .build(level: 'N5', entries: _entries)
      .questions
      .first;
  return VocabularyQuizAttempt(
    eventId: '30000000-0000-4000-8000-${event.toString().padLeft(12, '0')}',
    level: 'N5',
    completedAt: DateTime.utc(2026, 11, 29, 5, minute),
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

void _printJournalDiagnostic(String stage, Object error) {
  final osErrorCode = error is FileSystemException
      ? error.osError?.errorCode
      : null;
  // ignore: avoid_print
  print(
    'Quiz journal native storage failure at $stage '
    '(${error.runtimeType}; osErrorCode=$osErrorCode).',
  );
}

TransactionalVocabularyQuizAttemptJournal _journal(Directory root) =>
    TransactionalVocabularyQuizAttemptJournal(
      FileQuizJournalTransactions(
        root: root,
        onDiagnostic: _printJournalDiagnostic,
      ),
    );

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nihongo-quiz-journal-');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test(
    'reopens the same pending attempt after a new journal instance',
    () async {
      final attempt = _attempt();
      final first = _journal(root);
      expect(await first.loadPending(_ownerA), isEmpty);
      await first.enqueue(_ownerA, attempt);
      await first.close();

      final reopened = _journal(root);
      final pending = await reopened.loadPending(_ownerA);

      expect(pending, hasLength(1));
      expect(pending.single.toJson(), attempt.toJson());
      await reopened.close();
    },
  );

  test(
    'isolates owners and acknowledges only the matching owner/event',
    () async {
      final journal = _journal(root);
      final attempt = _attempt();
      await journal.enqueue(_ownerA, attempt);

      expect(await journal.loadPending(_ownerB), isEmpty);
      await journal.acknowledge(_ownerB, attempt.eventId);
      expect(await journal.loadPending(_ownerA), hasLength(1));

      await journal.acknowledge(_ownerA, attempt.eventId);
      expect(await journal.loadPending(_ownerA), isEmpty);
      await journal.close();
    },
  );

  test('exact replay is idempotent and changed payload conflicts', () async {
    final journal = _journal(root);
    final attempt = _attempt();
    await journal.enqueue(_ownerA, attempt);
    await journal.enqueue(_ownerA, attempt);

    final changed = _attempt(selectedIndex: 1);
    final changedWithSameId = VocabularyQuizAttempt(
      eventId: attempt.eventId,
      level: changed.level,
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
    await journal.close();
  });

  test('two journal instances serialize concurrent updates', () async {
    final first = _journal(root);
    final second = _journal(root);
    await Future.wait([
      first.enqueue(_ownerA, _attempt(event: 1)),
      second.enqueue(_ownerA, _attempt(event: 2, minute: 1)),
    ]);

    final reopened = _journal(root);
    expect(await reopened.loadPending(_ownerA), hasLength(2));
    await first.close();
    await second.close();
    await reopened.close();
  });

  test(
    'restores the previous committed state after an interrupted replacement',
    () async {
      final journal = _journal(root);
      final attempt = _attempt();
      await journal.enqueue(_ownerA, attempt);
      await journal.close();

      await File(
        '${root.path}/journal.json',
      ).rename('${root.path}/journal.backup');
      final reopened = _journal(root);
      expect(await reopened.loadPending(_ownerA), hasLength(1));
      await reopened.close();
    },
  );

  test('corrupt state fails closed and is not deleted', () async {
    final state = File('${root.path}/journal.json');
    await state.writeAsString('not-json');
    final journal = _journal(root);

    await expectLater(
      journal.loadPending(_ownerA),
      throwsA(
        isA<VocabularyQuizJournalFailure>().having(
          (error) => error.code,
          'code',
          VocabularyQuizJournalError.corrupt,
        ),
      ),
    );
    expect(await state.readAsString(), 'not-json');
    await journal.close();
  });

  test(
    'filesystem failure is safe and reports only diagnostic stage/type',
    () async {
      final blocker = File('${root.path}/not-a-directory');
      await blocker.writeAsString('occupied');
      String? diagnosticStage;
      Object? diagnosticError;
      final journal = TransactionalVocabularyQuizAttemptJournal(
        FileQuizJournalTransactions(
          root: Directory(blocker.path),
          onDiagnostic: (stage, error) {
            diagnosticStage = stage;
            diagnosticError = error;
          },
        ),
      );

      await expectLater(
        journal.loadPending(_ownerA),
        throwsA(
          isA<VocabularyQuizJournalFailure>().having(
            (error) => error.code,
            'code',
            VocabularyQuizJournalError.unavailable,
          ),
        ),
      );
      expect(diagnosticStage, 'create-directory');
      expect(diagnosticError, isA<FileSystemException>());
      final safeDiagnostic = diagnosticError! as FileSystemException;
      expect(safeDiagnostic.path, isNull);
      expect(safeDiagnostic.osError?.errorCode, isNotNull);
      expect(safeDiagnostic.toString(), isNot(contains(blocker.path)));
      await journal.close();
    },
  );
}
