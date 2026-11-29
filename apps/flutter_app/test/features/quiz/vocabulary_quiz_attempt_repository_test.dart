import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_repository.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz_progress.dart';

const _owner = '11111111-1111-4111-8111-111111111111';
const _itemIds = [
  '00000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000002',
  '00000000-0000-4000-8000-000000000003',
  '00000000-0000-4000-8000-000000000004',
];
const _expressions = ['私', '学生', '先生', '友達'];
const _readings = ['わたし', 'がくせい', 'せんせい', 'ともだち'];

String _eventId(int value) =>
    '10000000-0000-4000-8000-${value.toString().padLeft(12, '0')}';

VocabularyQuizRound _round() => const VocabularyQuizBuilder().build(
  level: 'N5',
  entries: List.generate(
    _itemIds.length,
    (index) => VocabularyQuizEntry(
      id: _itemIds[index],
      jlptLevel: 'N5',
      contentVersion: 1,
      expression: _expressions[index],
      reading: _readings[index],
      meaningVi: 'nghĩa $index',
      isActive: true,
    ),
  ),
);

VocabularyQuizAttempt _attempt() {
  final question = _round().questions.first;
  return VocabularyQuizAttempt(
    eventId: _eventId(1),
    level: 'N5',
    completedAt: DateTime.utc(2026, 11, 29, 5),
    answers: [
      VocabularyQuizAttemptAnswer(
        itemId: question.sourceId,
        contentVersion: question.contentVersion,
        choiceIds: question.options.map((option) => option.id).toList(),
        selectedOptionId: question.correctOptionId,
      ),
    ],
  );
}

final class _MemoryQuizAttemptJournal implements VocabularyQuizAttemptJournal {
  final records = <String, Map<String, VocabularyQuizAttempt>>{};
  bool failEnqueue = false;
  bool failAcknowledge = false;

  @override
  Future<void> enqueue(String ownerId, VocabularyQuizAttempt attempt) async {
    if (failEnqueue) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
    final ownerRecords = records.putIfAbsent(ownerId, () => {});
    final existing = ownerRecords[attempt.eventId];
    if (existing != null &&
        jsonEncode(existing.toJson()) != jsonEncode(attempt.toJson())) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.conflict,
      );
    }
    ownerRecords[attempt.eventId] = attempt;
  }

  @override
  Future<List<VocabularyQuizAttempt>> loadPending(String ownerId) async =>
      List.unmodifiable(
        records[ownerId]?.values ?? const <VocabularyQuizAttempt>[],
      );

  @override
  Future<void> acknowledge(String ownerId, String eventId) async {
    if (failAcknowledge) {
      throw const VocabularyQuizJournalFailure(
        VocabularyQuizJournalError.unavailable,
      );
    }
    records[ownerId]?.remove(eventId);
  }

  @override
  Future<void> close() async {}
}

Map<String, Object?> _receipt(VocabularyQuizAttempt attempt) => {
  'format_version': 'nd-quiz-attempt-result-1',
  'event_id': attempt.eventId,
  'level': attempt.level,
  'completed_at': attempt.completedAt.toIso8601String(),
  'answer_count': attempt.answers.length,
  'correct_count': 1,
};

Map<String, Object?> _historyItem(
  VocabularyQuizQuestion question, {
  required int event,
  required String completedAt,
  required bool correct,
}) {
  final selected = correct
      ? question.correctOptionId
      : question.options
            .firstWhere((option) => option.id != question.correctOptionId)
            .id;
  return {
    'event_id': _eventId(event),
    'level': 'N5',
    'completed_at': completedAt,
    'answer_count': 1,
    'correct_count': correct ? 1 : 0,
    'answer_results': [
      {
        'item_id': question.sourceId,
        'content_version': question.contentVersion,
        'choice_ids': question.options.map((option) => option.id).toList(),
        'selected_option_id': selected,
        'correct_option_id': question.correctOptionId,
        'is_correct': correct,
      },
    ],
  };
}

Map<String, Object?> _historyPage(
  List<Map<String, Object?>> items, {
  required bool hasMore,
}) => {
  'format_version': 'nd-quiz-attempt-history-1',
  'level': 'N5',
  'items': items,
  'has_more': hasMore,
  'next_cursor': hasMore
      ? {
          'completed_at': items.last['completed_at'],
          'event_id': items.last['event_id'],
        }
      : null,
};

CapturedReadyQuizSession _session({
  required CapturedQuizRpc rpc,
  bool Function(String ownerId, int generation)? current,
  String ownerId = _owner,
  int generation = 7,
}) => CapturedReadyQuizSession(
  ownerId: ownerId,
  generation: generation,
  isCurrent: current ?? (owner, capturedGeneration) => true,
  rpc: rpc,
);

void main() {
  test('submit uses captured RPC and never sends a client owner ID', () async {
    final attempt = _attempt();
    final calls = <({String name, Map<String, Object?> parameters})>[];
    final repository = CapturedVocabularyQuizAttemptRepository(
      journal: _MemoryQuizAttemptJournal(),
      captureSession: () => _session(
        rpc: (name, parameters) async {
          calls.add((name: name, parameters: parameters));
          return _receipt(attempt);
        },
      ),
    );

    final saved = await repository.submit(attempt);

    expect(calls, hasLength(1));
    expect(calls.single.name, 'submit_vocabulary_quiz_attempt');
    expect(calls.single.parameters.keys.toSet(), {'p_request'});
    final request = calls.single.parameters['p_request']! as Map;
    expect(request['event_id'], attempt.eventId);
    expect(request.containsKey('user_id'), isFalse);
    expect(request.containsKey('owner_id'), isFalse);
    expect(saved.ownerId, _owner);
    expect(saved.generation, 7);
    expect(saved.receipt.correctCount, 1);
    expect(saved.isCurrent, isTrue);
  });

  test('submit rejects a mismatched server receipt', () async {
    final attempt = _attempt();
    final repository = CapturedVocabularyQuizAttemptRepository(
      journal: _MemoryQuizAttemptJournal(),
      captureSession: () => _session(
        rpc: (_, __) async => {..._receipt(attempt), 'event_id': _eventId(2)},
      ),
    );

    await expectLater(
      repository.submit(attempt),
      throwsA(isA<FormatException>()),
    );
  });

  test('server errors are mapped to fixed safe Vietnamese messages', () async {
    final repository = CapturedVocabularyQuizAttemptRepository(
      journal: _MemoryQuizAttemptJournal(),
      captureSession: () => _session(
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
        isA<VocabularyQuizRepositoryFailure>()
            .having((error) => error.code, 'code', 'SYNC_CONFLICT')
            .having(
              (error) => error.messageVi,
              'messageVi',
              'Lượt kiểm tra đã được gửi với dữ liệu khác.',
            )
            .having(
              (error) => error.toString().contains('refresh_token'),
              'redacted',
              isFalse,
            ),
      ),
    );
  });

  test('transport exceptions never escape with their raw details', () async {
    final repository = CapturedVocabularyQuizAttemptRepository(
      journal: _MemoryQuizAttemptJournal(),
      captureSession: () => _session(
        rpc: (_, __) async => throw StateError('refresh_token=private-value'),
      ),
    );

    await expectLater(
      repository.submit(_attempt()),
      throwsA(
        isA<VocabularyQuizRepositoryFailure>()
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

  test(
    'late submit response is discarded after the captured generation changes',
    () async {
      final response = Completer<Object?>();
      final started = Completer<void>();
      var current = true;
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: _MemoryQuizAttemptJournal(),
        captureSession: () => _session(
          current: (_, __) => current,
          rpc: (_, __) {
            if (!started.isCompleted) started.complete();
            return response.future;
          },
        ),
      );

      final pending = repository.submit(_attempt());
      await started.future;
      current = false;
      response.complete(_receipt(_attempt()));

      await expectLater(pending, throwsA(isA<VocabularyQuizSessionChanged>()));
    },
  );

  test(
    'history follows exact microsecond keyset cursor and owner scope',
    () async {
      final round = _round();
      final question = round.questions.first;
      final first = _historyItem(
        question,
        event: 1,
        completedAt: '2026-11-29T05:00:00.000000Z',
        correct: false,
      );
      final second = _historyItem(
        question,
        event: 2,
        completedAt: '2026-11-29T04:00:00.000000Z',
        correct: true,
      );
      final calls = <Map<String, Object?>>[];
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: _MemoryQuizAttemptJournal(),
        captureSession: () => _session(
          rpc: (name, parameters) async {
            expect(name, 'get_vocabulary_quiz_attempt_history');
            calls.add(Map.of(parameters));
            return calls.length == 1
                ? _historyPage([first], hasMore: true)
                : _historyPage([second], hasMore: false);
          },
        ),
      );

      final snapshot = await repository.loadAllHistory('N5');

      expect(calls, hasLength(2));
      expect(calls.first['p_before_completed_at'], isNull);
      expect(calls.first['p_before_event_id'], isNull);
      expect(calls[1]['p_before_completed_at'], '2026-11-29T05:00:00.000000Z');
      expect(calls[1]['p_before_event_id'], _eventId(1));
      expect(snapshot.ownerId, _owner);
      expect(snapshot.generation, 7);
      expect(snapshot.records, hasLength(2));
      expect(
        snapshot.records.every((record) => record.ownerId == _owner),
        isTrue,
      );

      final progress = deriveVocabularyQuizProgress(
        ownerId: _owner,
        level: 'N5',
        currentQuestions: round.questions,
        history: snapshot.records,
      );
      expect(progress.answerCount, 2);
      expect(progress.correctCount, 1);
      expect(progress.needsReview.single.itemId, question.sourceId);
    },
  );

  test(
    'history rejects server totals that disagree with answer results',
    () async {
      final question = _round().questions.first;
      final item = _historyItem(
        question,
        event: 1,
        completedAt: '2026-11-29T05:00:00.000000Z',
        correct: false,
      )..['correct_count'] = 1;
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: _MemoryQuizAttemptJournal(),
        captureSession: () => _session(
          rpc: (_, __) async => _historyPage([item], hasMore: false),
        ),
      );

      await expectLater(
        repository.loadAllHistory('N5'),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test(
    'history rejects a cursor that does not identify the last row',
    () async {
      final item = _historyItem(
        _round().questions.first,
        event: 1,
        completedAt: '2026-11-29T05:00:00.000000Z',
        correct: true,
      );
      final page = _historyPage([item], hasMore: true);
      page['next_cursor'] = {
        'completed_at': '2026-11-29T04:00:00.000000Z',
        'event_id': _eventId(2),
      };
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: _MemoryQuizAttemptJournal(),
        captureSession: () => _session(rpc: (_, __) async => page),
      );

      await expectLater(
        repository.loadAllHistory('N5'),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test(
    'account switch during history read prevents a second page request',
    () async {
      final item = _historyItem(
        _round().questions.first,
        event: 1,
        completedAt: '2026-11-29T05:00:00.000000Z',
        correct: true,
      );
      var current = true;
      var calls = 0;
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: _MemoryQuizAttemptJournal(),
        captureSession: () => _session(
          current: (_, __) => current,
          rpc: (_, __) async {
            calls++;
            current = false;
            return _historyPage([item], hasMore: true);
          },
        ),
      );

      await expectLater(
        repository.loadAllHistory('N5'),
        throwsA(isA<VocabularyQuizSessionChanged>()),
      );
      expect(calls, 1);
    },
  );

  test('missing ready session fails closed without calling RPC', () async {
    final repository = CapturedVocabularyQuizAttemptRepository(
      journal: _MemoryQuizAttemptJournal(),
      captureSession: () => null,
    );

    await expectLater(
      repository.loadAllHistory('N5'),
      throwsA(isA<VocabularyQuizSessionUnavailable>()),
    );
  });
  test(
    'retains the exact immutable attempt when the RPC response is uncertain',
    () async {
      final attempt = _attempt();
      final journal = _MemoryQuizAttemptJournal();
      final session = _session(
        rpc: (_, __) async => throw StateError('redacted transport failure'),
      );
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: journal,
        captureSession: () => session,
      );

      await expectLater(
        repository.submit(attempt),
        throwsA(
          isA<VocabularyQuizRepositoryFailure>().having(
            (error) => error.code,
            'code',
            'NETWORK_UNAVAILABLE',
          ),
        ),
      );

      final pending = await repository.loadPendingAttempts();
      expect(pending.isCurrent, isTrue);
      expect(pending.records, hasLength(1));
      expect(pending.records.single.ownerId, _owner);
      expect(pending.records.single.attempt.toJson(), attempt.toJson());
    },
  );

  test(
    'journal write failure prevents the RPC from being dispatched',
    () async {
      final journal = _MemoryQuizAttemptJournal()..failEnqueue = true;
      var calls = 0;
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: journal,
        captureSession: () => _session(
          rpc: (_, __) async {
            calls++;
            return _receipt(_attempt());
          },
        ),
      );

      await expectLater(
        repository.submit(_attempt()),
        throwsA(
          isA<VocabularyQuizRepositoryFailure>().having(
            (error) => error.code,
            'code',
            'LOCAL_STORAGE_UNAVAILABLE',
          ),
        ),
      );
      expect(calls, 0);
    },
  );

  test(
    'valid receipt acknowledges the local attempt only after validation',
    () async {
      final attempt = _attempt();
      final journal = _MemoryQuizAttemptJournal();
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: journal,
        captureSession: () => _session(rpc: (_, __) async => _receipt(attempt)),
      );

      await repository.submit(attempt);

      expect(await journal.loadPending(_owner), isEmpty);
    },
  );

  test(
    'local acknowledgement failure retains the same event for safe replay',
    () async {
      final attempt = _attempt();
      final journal = _MemoryQuizAttemptJournal()..failAcknowledge = true;
      final requests = <Map<String, Object?>>[];
      final repository = CapturedVocabularyQuizAttemptRepository(
        journal: journal,
        captureSession: () => _session(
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
          isA<VocabularyQuizRepositoryFailure>()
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
    'late A response leaves a durable A record invisible to account B',
    () async {
      final attempt = _attempt();
      final journal = _MemoryQuizAttemptJournal();
      var ownerACurrent = true;
      final repositoryA = CapturedVocabularyQuizAttemptRepository(
        journal: journal,
        captureSession: () => _session(
          ownerId: _owner,
          current: (owner, generation) =>
              owner == _owner && generation == 7 && ownerACurrent,
          rpc: (_, __) async {
            ownerACurrent = false;
            return _receipt(attempt);
          },
        ),
      );

      await expectLater(
        repositoryA.submit(attempt),
        throwsA(isA<VocabularyQuizSessionChanged>()),
      );

      final ownerB = '22222222-2222-4222-8222-222222222222';
      final repositoryB = CapturedVocabularyQuizAttemptRepository(
        journal: journal,
        captureSession: () => _session(
          ownerId: ownerB,
          generation: 8,
          rpc: (_, __) async => _receipt(attempt),
        ),
      );
      final pendingB = await repositoryB.loadPendingAttempts();

      expect(await journal.loadPending(_owner), hasLength(1));
      expect(pendingB.records, isEmpty);
      expect(pendingB.ownerId, ownerB);
    },
  );
}
