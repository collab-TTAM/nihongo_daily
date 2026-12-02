import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/application/grammar_quiz_provider.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_attempt_journal.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_attempt_repository.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_repository.dart'
    show CapturedReadyQuizSession, CapturedQuizRpc;
import 'package:nihongo_daily/features/quiz/domain/grammar_quiz.dart';

const _owner = '11111111-1111-4111-8111-111111111111';
const _ids = [
  '22222222-2222-4222-8222-222222222201',
  '22222222-2222-4222-8222-222222222202',
  '22222222-2222-4222-8222-222222222203',
  '22222222-2222-4222-8222-222222222204',
];

GrammarQuizRound _round() => const GrammarQuizBuilder().build(
  level: 'N5',
  entries: [
    GrammarQuizEntry(
      id: _ids[0],
      jlptLevel: 'N5',
      contentVersion: 1,
      title: 'Mẫu câu 1',
      pattern: 'N1 は N2 です',
      meaningVi: 'N1 là N2',
      explanationVi: 'Giải thích 1',
      usageNotesVi: [],
      commonMistakes: [],
      examples: [],
      isActive: true,
    ),
    GrammarQuizEntry(
      id: _ids[1],
      jlptLevel: 'N5',
      contentVersion: 1,
      title: 'Mẫu câu 2',
      pattern: 'N1 は N2 ではありません',
      meaningVi: 'N1 không phải N2',
      explanationVi: 'Giải thích 2',
      usageNotesVi: [],
      commonMistakes: [],
      examples: [],
      isActive: true,
    ),
    GrammarQuizEntry(
      id: _ids[2],
      jlptLevel: 'N5',
      contentVersion: 1,
      title: 'Mẫu câu 3',
      pattern: 'N1 は N2 ですか',
      meaningVi: 'N1 có phải N2 không',
      explanationVi: 'Giải thích 3',
      usageNotesVi: [],
      commonMistakes: [],
      examples: [],
      isActive: true,
    ),
    GrammarQuizEntry(
      id: _ids[3],
      jlptLevel: 'N5',
      contentVersion: 1,
      title: 'Mẫu câu 4',
      pattern: 'N1 の N2',
      meaningVi: 'N2 của N1',
      explanationVi: 'Giải thích 4',
      usageNotesVi: [],
      commonMistakes: [],
      examples: [],
      isActive: true,
    ),
  ],
);

GrammarQuizAttempt _attempt() {
  final round = _round();
  var session = GrammarQuizSession(round);
  for (final question in round.questions) {
    session = session.answer(
      questionId: question.questionId,
      optionId: question.correctOptionId,
    );
    session = session.next(question.questionId);
  }
  return GrammarQuizAttempt.fromSession(
    eventId: '33333333-3333-4333-8333-333333333301',
    completedAt: DateTime.utc(2026, 12, 2, 5),
    session: session,
  );
}

CapturedReadyQuizSession _captured({
  String ownerId = _owner,
  required CapturedQuizRpc rpc,
  bool Function(String ownerId, int generation)? isCurrent,
  int generation = 7,
}) => CapturedReadyQuizSession(
  ownerId: ownerId,
  generation: generation,
  isCurrent: isCurrent ?? (ownerId, capturedGeneration) => true,
  rpc: rpc,
);

Map<String, Object?> _receipt(GrammarQuizAttempt attempt) => {
  'format_version': 'nd-grammar-quiz-attempt-result-1',
  'event_id': attempt.eventId,
  'level': attempt.level,
  'completed_at': attempt.toJson()['completed_at'],
  'answer_count': attempt.answers.length,
  'correct_count': attempt.answers.length,
};

final class _MemoryGrammarQuizAttemptJournal
    implements GrammarQuizAttemptJournal {
  final Map<String, Map<String, GrammarQuizAttempt>> _records = {};
  bool failEnqueue = false;
  bool failAcknowledge = false;
  bool closed = false;

  @override
  Future<void> enqueue(String ownerId, GrammarQuizAttempt attempt) async {
    if (closed || failEnqueue) {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
    final ownerRecords = _records.putIfAbsent(ownerId, () => {});
    final existing = ownerRecords[attempt.eventId];
    if (existing != null &&
        jsonEncode(existing.toJson()) != jsonEncode(attempt.toJson())) {
      throw const GrammarQuizJournalFailure(GrammarQuizJournalError.conflict);
    }
    ownerRecords[attempt.eventId] = GrammarQuizAttempt.fromJson(
      attempt.toJson(),
    );
  }

  @override
  Future<List<GrammarQuizAttempt>> loadPending(String ownerId) async {
    if (closed) {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
    final attempts = (_records[ownerId]?.values.toList() ?? [])
      ..sort((left, right) {
        final time = left.completedAt.compareTo(right.completedAt);
        return time == 0 ? left.eventId.compareTo(right.eventId) : time;
      });
    return List.unmodifiable(attempts);
  }

  @override
  Future<void> acknowledge(String ownerId, String eventId) async {
    if (closed || failAcknowledge) {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
    _records[ownerId]?.remove(eventId);
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

void main() {
  test('submit uses the captured RPC and sends no client owner ID', () async {
    final attempt = _attempt();
    final calls = <({String name, Map<String, Object?> parameters})>[];
    final repository = CapturedGrammarQuizAttemptRepository(
      journal: _MemoryGrammarQuizAttemptJournal(),
      captureSession: () => _captured(
        rpc: (name, parameters) async {
          calls.add((name: name, parameters: parameters));
          return _receipt(attempt);
        },
      ),
    );

    final saved = await repository.submit(attempt);

    expect(calls, hasLength(1));
    expect(calls.single.name, 'submit_grammar_quiz_attempt');
    expect(calls.single.parameters.keys.toSet(), {'p_request'});
    final request = calls.single.parameters['p_request']! as Map;
    expect(request, attempt.toJson());
    expect(request.containsKey('user_id'), isFalse);
    expect(request.containsKey('owner_id'), isFalse);
    expect(saved.ownerId, _owner);
    expect(saved.generation, 7);
    expect(saved.receipt.answerCount, attempt.answers.length);
    expect(saved.receipt.correctCount, attempt.answers.length);
    expect(saved.isCurrent, isTrue);
  });

  test('a stale captured session is rejected before RPC dispatch', () async {
    var calls = 0;
    final repository = CapturedGrammarQuizAttemptRepository(
      journal: _MemoryGrammarQuizAttemptJournal(),
      captureSession: () => _captured(
        isCurrent: (_, __) => false,
        rpc: (_, __) async {
          calls++;
          return _receipt(_attempt());
        },
      ),
    );

    await expectLater(
      repository.submit(_attempt()),
      throwsA(isA<GrammarQuizAttemptSessionUnavailable>()),
    );
    expect(calls, 0);
  });

  test('a late receipt after account replacement is discarded', () async {
    final attempt = _attempt();
    final response = Completer<Object?>();
    var current = true;
    final repository = CapturedGrammarQuizAttemptRepository(
      journal: _MemoryGrammarQuizAttemptJournal(),
      captureSession: () => _captured(
        isCurrent: (_, __) => current,
        rpc: (_, __) => response.future,
      ),
    );

    final pending = repository.submit(attempt);
    await Future<void>.delayed(Duration.zero);
    current = false;
    response.complete(_receipt(attempt));

    await expectLater(
      pending,
      throwsA(isA<GrammarQuizAttemptSessionChanged>()),
    );
  });

  test('server receipt must match the immutable attempt exactly', () async {
    final attempt = _attempt();
    final repository = CapturedGrammarQuizAttemptRepository(
      journal: _MemoryGrammarQuizAttemptJournal(),
      captureSession: () => _captured(
        rpc: (_, __) async => {
          ..._receipt(attempt),
          'correct_count': attempt.answers.length + 1,
        },
      ),
    );

    await expectLater(
      repository.submit(attempt),
      throwsA(isA<FormatException>()),
    );
  });

  test(
    'server errors map to fixed messages without echoing raw details',
    () async {
      final repository = CapturedGrammarQuizAttemptRepository(
        journal: _MemoryGrammarQuizAttemptJournal(),
        captureSession: () => _captured(
          rpc: (_, __) async => {
            'code': 'SYNC_CONFLICT',
            'message_vi': 'refresh_token=must-not-escape',
            'retryable': false,
          },
        ),
      );

      await expectLater(
        repository.submit(_attempt()),
        throwsA(
          isA<GrammarQuizAttemptRepositoryFailure>()
              .having((error) => error.code, 'code', 'SYNC_CONFLICT')
              .having(
                (error) => error.messageVi,
                'messageVi',
                'Lượt luyện ngữ pháp đã được gửi với dữ liệu khác.',
              )
              .having(
                (error) => error.toString().contains('refresh_token'),
                'redacted',
                isFalse,
              ),
        ),
      );
    },
  );

  test('transport exceptions are redacted and retryable', () async {
    final repository = CapturedGrammarQuizAttemptRepository(
      journal: _MemoryGrammarQuizAttemptJournal(),
      captureSession: () => _captured(
        rpc: (_, __) async => throw StateError('refresh_token=private-value'),
      ),
    );

    await expectLater(
      repository.submit(_attempt()),
      throwsA(
        isA<GrammarQuizAttemptRepositoryFailure>()
            .having((error) => error.code, 'code', 'NETWORK_UNAVAILABLE')
            .having((error) => error.retryable, 'retryable', isTrue)
            .having(
              (error) => error.toString().contains('private-value'),
              'redacted',
              isFalse,
            ),
      ),
    );
  });

  test('the default grammar attempt repository remains unavailable', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(grammarQuizAttemptRepositoryProvider), isNull);
  });

  test(
    'journal writes the immutable attempt before RPC and acknowledges a valid receipt',
    () async {
      final attempt = _attempt();
      final journal = _MemoryGrammarQuizAttemptJournal();
      var pendingDuringRpc = 0;
      final repository = CapturedGrammarQuizAttemptRepository(
        journal: journal,
        captureSession: () => _captured(
          rpc: (_, __) async {
            pendingDuringRpc = (await journal.loadPending(_owner)).length;
            return _receipt(attempt);
          },
        ),
      );

      final saved = await repository.submit(attempt);

      expect(pendingDuringRpc, 1);
      expect(saved.receipt.eventId, attempt.eventId);
      expect(await journal.loadPending(_owner), isEmpty);
    },
  );

  test('journal write failure prevents RPC dispatch', () async {
    final journal = _MemoryGrammarQuizAttemptJournal()..failEnqueue = true;
    var calls = 0;
    final repository = CapturedGrammarQuizAttemptRepository(
      journal: journal,
      captureSession: () => _captured(
        rpc: (_, __) async {
          calls++;
          return _receipt(_attempt());
        },
      ),
    );

    await expectLater(
      repository.submit(_attempt()),
      throwsA(
        isA<GrammarQuizAttemptRepositoryFailure>()
            .having((error) => error.code, 'code', 'LOCAL_STORAGE_UNAVAILABLE')
            .having((error) => error.retryable, 'retryable', isTrue),
      ),
    );
    expect(calls, 0);
  });

  test(
    'uncertain RPC response retains the same event ID and payload for retry',
    () async {
      final attempt = _attempt();
      final journal = _MemoryGrammarQuizAttemptJournal();
      final requests = <Map<String, Object?>>[];
      var unavailable = true;
      final repository = CapturedGrammarQuizAttemptRepository(
        journal: journal,
        captureSession: () => _captured(
          rpc: (_, parameters) async {
            requests.add(
              Map<String, Object?>.from(parameters['p_request']! as Map),
            );
            if (unavailable) throw StateError('refresh_token=private-value');
            return _receipt(attempt);
          },
        ),
      );

      await expectLater(
        repository.submit(attempt),
        throwsA(
          isA<GrammarQuizAttemptRepositoryFailure>()
              .having((error) => error.code, 'code', 'NETWORK_UNAVAILABLE')
              .having(
                (error) => error.toString().contains('private-value'),
                'redacted',
                isFalse,
              ),
        ),
      );
      expect(await journal.loadPending(_owner), hasLength(1));
      unavailable = false;
      final saved = await repository.submit(attempt);

      expect(requests, hasLength(2));
      expect(requests[0], requests[1]);
      expect(saved.receipt.eventId, attempt.eventId);
      expect(await journal.loadPending(_owner), isEmpty);
    },
  );

  test(
    'local acknowledgement failure retains the pending grammar attempt for exact replay',
    () async {
      final attempt = _attempt();
      final journal = _MemoryGrammarQuizAttemptJournal()
        ..failAcknowledge = true;
      final requests = <Map<String, Object?>>[];
      final repository = CapturedGrammarQuizAttemptRepository(
        journal: journal,
        captureSession: () => _captured(
          rpc: (_, parameters) async {
            requests.add(
              Map<String, Object?>.from(parameters['p_request']! as Map),
            );
            return _receipt(attempt);
          },
        ),
      );

      await expectLater(
        repository.submit(attempt),
        throwsA(
          isA<GrammarQuizAttemptRepositoryFailure>()
              .having(
                (error) => error.code,
                'code',
                'LOCAL_STORAGE_UNAVAILABLE',
              )
              .having((error) => error.retryable, 'retryable', isTrue),
        ),
      );
      expect(await journal.loadPending(_owner), hasLength(1));

      journal.failAcknowledge = false;
      final replay = await repository.submit(attempt);

      expect(requests, hasLength(2));
      expect(requests[0], requests[1]);
      expect(replay.receipt.eventId, attempt.eventId);
      expect(await journal.loadPending(_owner), isEmpty);
    },
  );

  test(
    'pending snapshots are owner-bound and capture the ready generation',
    () async {
      final attempt = _attempt();
      final journal = _MemoryGrammarQuizAttemptJournal();
      await journal.enqueue(_owner, attempt);
      const ownerB = '22222222-2222-4222-8222-222222222222';
      final repositoryA = CapturedGrammarQuizAttemptRepository(
        journal: journal,
        captureSession: () =>
            _captured(rpc: (_, __) async => _receipt(attempt)),
      );
      final repositoryB = CapturedGrammarQuizAttemptRepository(
        journal: journal,
        captureSession: () => _captured(
          ownerId: ownerB,
          generation: 8,
          rpc: (_, __) async => _receipt(attempt),
        ),
      );

      final snapshotA = await repositoryA.loadPendingAttempts();
      final snapshotB = await repositoryB.loadPendingAttempts();

      expect(snapshotA.ownerId, _owner);
      expect(snapshotA.generation, 7);
      expect(snapshotA.attempts.single.toJson(), attempt.toJson());
      expect(snapshotB.ownerId, ownerB);
      expect(snapshotB.generation, 8);
      expect(snapshotB.attempts, isEmpty);
    },
  );
}
Formatted 1 file (1 changed) in 0.36 seconds.
