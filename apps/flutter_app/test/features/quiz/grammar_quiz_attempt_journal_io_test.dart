import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_attempt_journal.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal_io.dart'
    show FileQuizJournalTransactions;
import 'package:nihongo_daily/features/quiz/domain/grammar_quiz.dart';

const _ownerA = '11111111-1111-4111-8111-111111111111';
const _ownerB = '22222222-2222-4222-8222-222222222222';
const _ids = [
  '50000000-0000-4000-8000-000000000001',
  '50000000-0000-4000-8000-000000000002',
  '50000000-0000-4000-8000-000000000003',
  '50000000-0000-4000-8000-000000000004',
];

GrammarQuizAttempt _attempt({
  int event = 1,
  int selectedIndex = 0,
  int minute = 0,
}) {
  final entries = [
    for (var index = 0; index < 4; index++)
      GrammarQuizEntry(
        id: _ids[index],
        jlptLevel: 'N5',
        contentVersion: 1,
        title: 'Mẫu câu $index',
        pattern: 'Mẫu câu số $index',
        meaningVi: 'Ý nghĩa $index',
        explanationVi: 'Giải thích $index',
        usageNotesVi: const [],
        commonMistakes: const [],
        examples: const [],
        isActive: true,
      ),
  ];
  final round = const GrammarQuizBuilder().build(level: 'N5', entries: entries);
  var session = GrammarQuizSession(round);
  for (final question in round.questions) {
    session = session.answer(
      questionId: question.questionId,
      optionId: question.options[selectedIndex % question.options.length].id,
    );
    session = session.next(question.questionId);
  }
  return GrammarQuizAttempt.fromSession(
    eventId: '60000000-0000-4000-8000-' + event.toString().padLeft(12, '0'),
    completedAt: DateTime.utc(2026, 12, 2, 5, minute),
    session: session,
  );
}

TransactionalGrammarQuizAttemptJournal _journal(Directory root) =>
    TransactionalGrammarQuizAttemptJournal(
      FileQuizJournalTransactions(root: root),
    );

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nihongo-grammar-journal-');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test(
    'reopens the same pending grammar attempt after a new journal instance',
    () async {
      final attempt = _attempt();
      final first = _journal(root);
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
    'isolates grammar owners and acknowledges only the matching event',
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

  test(
    'exact grammar replay is idempotent and changed payload conflicts',
    () async {
      final journal = _journal(root);
      final attempt = _attempt();
      await journal.enqueue(_ownerA, attempt);
      await journal.enqueue(_ownerA, attempt);

      final changed = _attempt(selectedIndex: 1);
      final changedWithSameId = GrammarQuizAttempt(
        eventId: attempt.eventId,
        level: changed.level,
        completedAt: attempt.completedAt,
        answers: changed.answers,
      );
      await expectLater(
        journal.enqueue(_ownerA, changedWithSameId),
        throwsA(
          isA<GrammarQuizJournalFailure>().having(
            (error) => error.code,
            'code',
            GrammarQuizJournalError.conflict,
          ),
        ),
      );
      expect(await journal.loadPending(_ownerA), hasLength(1));
      await journal.close();
    },
  );

  test('two grammar journal instances serialize concurrent updates', () async {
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

  test('corrupt grammar state fails closed and is not deleted', () async {
    final state = File(root.path + '/journal.json');
    await state.writeAsString('not-json');
    final journal = _journal(root);

    await expectLater(
      journal.loadPending(_ownerA),
      throwsA(
        isA<GrammarQuizJournalFailure>().having(
          (error) => error.code,
          'code',
          GrammarQuizJournalError.corrupt,
        ),
      ),
    );
    expect(await state.readAsString(), 'not-json');
    await journal.close();
  });

  test(
    'grammar filesystem failure is mapped to a safe storage error',
    () async {
      final blocker = File(root.path + '/not-a-directory');
      await blocker.writeAsString('occupied');
      final journal = TransactionalGrammarQuizAttemptJournal(
        FileQuizJournalTransactions(root: Directory(blocker.path)),
      );

      await expectLater(
        journal.loadPending(_ownerA),
        throwsA(
          isA<GrammarQuizJournalFailure>().having(
            (error) => error.code,
            'code',
            GrammarQuizJournalError.unavailable,
          ),
        ),
      );
      await journal.close();
    },
  );
}
Formatted 1 file (1 changed) in 0.27 seconds.
