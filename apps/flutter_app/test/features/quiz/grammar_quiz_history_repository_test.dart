import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_history_repository.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_repository.dart'
    show CapturedReadyQuizSession, CapturedQuizRpc;

const _owner = '11111111-1111-4111-8111-111111111111';

String _eventId(int value) =>
    '10000000-0000-4000-8000-' + value.toString().padLeft(12, '0');
String _itemId(int value) =>
    '20000000-0000-4000-8000-' + value.toString().padLeft(12, '0');
String _choiceId(int value) =>
    '30000000-0000-4000-8000-' + value.toString().padLeft(12, '0');

Map<String, Object?> _record({
  required int event,
  String completedAt = '2026-12-02T05:00:00.000000Z',
  String level = 'N5',
  bool correct = true,
}) {
  final itemId = _itemId(1);
  final choices = [itemId, _choiceId(1), _choiceId(2), _choiceId(3)];
  final selected = correct ? itemId : _choiceId(1);
  return {
    'event_id': _eventId(event),
    'level': level,
    'completed_at': completedAt,
    'answer_count': 1,
    'correct_count': correct ? 1 : 0,
    'answer_results': [
      {
        'item_id': itemId,
        'content_version': 1,
        'choice_ids': choices,
        'choice_versions': [1, 1, 1, 1],
        'selected_option_id': selected,
        'correct_option_id': itemId,
        'is_correct': correct,
      },
    ],
  };
}

Map<String, Object?> _page(
  List<Map<String, Object?>> items, {
  String level = 'N5',
  bool hasMore = false,
}) => {
  'format_version': 'nd-grammar-quiz-attempt-history-1',
  'level': level,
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
  test(
    'captured grammar history follows exact microsecond keyset cursor and owner scope',
    () async {
      final firstItems = [
        for (var event = 100; event >= 1; event--) _record(event: event),
      ];
      final secondItem = _record(
        event: 0,
        completedAt: '2026-12-01T05:00:00.000000Z',
      );
      final calls = <Map<String, Object?>>[];
      final session = _session(
        rpc: (name, parameters) async {
          expect(name, 'get_grammar_quiz_attempt_history');
          calls.add(Map.of(parameters));
          return calls.length == 1
              ? _page(firstItems, hasMore: true)
              : _page([secondItem]);
        },
      );
      final repository = CapturedGrammarQuizHistoryRepository(
        captureSession: () => session,
      );

      final snapshot = await repository.loadAllHistory('N5');

      expect(calls, hasLength(2));
      expect(calls.first.keys.toSet(), {
        'p_level',
        'p_before_completed_at',
        'p_before_event_id',
        'p_limit',
      });
      expect(calls.first['p_level'], 'N5');
      expect(calls.first['p_before_completed_at'], isNull);
      expect(calls.first['p_before_event_id'], isNull);
      expect(calls.first['p_limit'], 100);
      expect(calls[1]['p_before_completed_at'], firstItems.last['completed_at']);
      expect(calls[1]['p_before_event_id'], _eventId(1));
      expect(calls.every((call) => !call.containsKey('user_id')), isTrue);
      expect(calls.every((call) => !call.containsKey('owner_id')), isTrue);
      expect(snapshot.ownerId, _owner);
      expect(snapshot.generation, 7);
      expect(snapshot.level, 'N5');
      expect(snapshot.records, hasLength(101));
      expect(snapshot.records.first.eventId, _eventId(100));
      expect(snapshot.records[99].eventId, _eventId(1));
      expect(snapshot.records.last.eventId, _eventId(0));
      expect(snapshot.records.first.answers.single.choiceVersions, [1, 1, 1, 1]);
      expect(snapshot.isCurrent, isTrue);
    },
  );

  test('N4 history loads independently from bundled grammar content', () async {
    final session = _session(
      rpc: (name, parameters) async {
        expect(name, 'get_grammar_quiz_attempt_history');
        expect(parameters['p_level'], 'N4');
        return _page(const [], level: 'N4');
      },
    );
    final snapshot = await CapturedGrammarQuizHistoryRepository(
      captureSession: () => session,
    ).loadAllHistory('N4');

    expect(snapshot.level, 'N4');
    expect(snapshot.records, isEmpty);
    expect(snapshot.isCurrent, isTrue);
  });

  test(
    'late grammar history response is discarded after session generation changes',
    () async {
      final response = Completer<Object?>();
      final started = Completer<void>();
      var current = true;
      final session = _session(
        current: (_, __) => current,
        rpc: (name, parameters) {
          if (!started.isCompleted) started.complete();
          return response.future;
        },
      );
      final repository = CapturedGrammarQuizHistoryRepository(
        captureSession: () => session,
      );

      final pending = repository.loadAllHistory('N5');
      await started.future;
      current = false;
      response.complete(_page([_record(event: 1)]));

      await expectLater(
        pending,
        throwsA(isA<GrammarQuizHistorySessionChanged>()),
      );
    },
  );

  test('malformed grammar answer snapshots fail closed', () async {
    final record = _record(event: 1);
    final answer = (record['answer_results']! as List).single
        as Map<String, Object?>;
    answer['choice_versions'] = [1, 1, 1];

    final repository = CapturedGrammarQuizHistoryRepository(
      captureSession: () => _session(
        rpc: (_, __) async => _page([record]),
      ),
    );

    await expectLater(
      repository.loadAllHistory('N5'),
      throwsA(isA<FormatException>()),
    );
  });


  test('grammar history totals must match validated answers', () async {
    final record = _record(event: 1);
    record['correct_count'] = 0;
    final repository = CapturedGrammarQuizHistoryRepository(
      captureSession: () => _session(
        rpc: (_, __) async => _page([record]),
      ),
    );

    await expectLater(
      repository.loadAllHistory('N5'),
      throwsA(isA<FormatException>()),
    );
  });

  test('history cursor must match the final page record', () async {
    final items = [
      for (var event = 100; event >= 1; event--) _record(event: event),
    ];
    final page = _page(items, hasMore: true);
    page['next_cursor'] = {
      'completed_at': items.last['completed_at'],
      'event_id': _eventId(2),
    };
    final repository = CapturedGrammarQuizHistoryRepository(
      captureSession: () => _session(rpc: (_, __) async => page),
    );

    await expectLater(
      repository.loadAllHistory('N5'),
      throwsA(isA<FormatException>()),
    );
  });

  test('grammar history server and transport errors are redacted', () async {
    final serverFailure = CapturedGrammarQuizHistoryRepository(
      captureSession: () => _session(
        rpc: (_, __) async => {
          'code': 'INTERNAL_ERROR',
          'message_vi': 'refresh_token=private-secret',
          'retryable': true,
        },
      ),
    );
    await expectLater(
      serverFailure.loadAllHistory('N5'),
      throwsA(
        isA<GrammarQuizHistoryRepositoryFailure>()
            .having((error) => error.code, 'code', 'INTERNAL_ERROR')
            .having((error) => error.retryable, 'retryable', isTrue)
            .having(
              (error) => error.toString().contains('private-secret'),
              'redacted',
              isFalse,
            ),
      ),
    );

    final transportFailure = CapturedGrammarQuizHistoryRepository(
      captureSession: () => _session(
        rpc: (_, __) async => throw StateError('refresh_token=private-secret'),
      ),
    );
    await expectLater(
      transportFailure.loadAllHistory('N5'),
      throwsA(
        isA<GrammarQuizHistoryRepositoryFailure>()
            .having((error) => error.code, 'code', 'NETWORK_UNAVAILABLE')
            .having((error) => error.retryable, 'retryable', isTrue)
            .having(
              (error) => error.toString().contains('private-secret'),
              'redacted',
              isFalse,
            ),
      ),
    );
  });

  test('unsupported grammar history level is rejected before RPC', () async {
    var calls = 0;
    final repository = CapturedGrammarQuizHistoryRepository(
      captureSession: () => _session(
        rpc: (_, __) async {
          calls++;
          return _page(const []);
        },
      ),
    );

    await expectLater(
      repository.loadAllHistory('N3'),
      throwsA(isA<FormatException>()),
    );
    expect(calls, 0);
  });

  test('a repeated event on a later page is rejected', () async {
    final firstItems = [
      for (var event = 100; event >= 1; event--) _record(event: event),
    ];
    var calls = 0;
    final repository = CapturedGrammarQuizHistoryRepository(
      captureSession: () => _session(
        rpc: (_, __) async {
          calls++;
          return calls == 1
              ? _page(firstItems, hasMore: true)
              : _page([
                  _record(
                    event: 1,
                    completedAt: '2026-12-01T05:00:00.000000Z',
                  ),
                ]);
        },
      ),
    );

    await expectLater(
      repository.loadAllHistory('N5'),
      throwsA(isA<FormatException>()),
    );
    expect(calls, 2);
  });

  test('missing captured session cannot call the history RPC', () async {
    final repository = CapturedGrammarQuizHistoryRepository(
      captureSession: () => null,
    );

    await expectLater(
      repository.loadAllHistory('N5'),
      throwsA(isA<GrammarQuizHistorySessionUnavailable>()),
    );
  });
}
