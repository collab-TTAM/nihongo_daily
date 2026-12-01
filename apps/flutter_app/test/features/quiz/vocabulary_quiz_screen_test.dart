import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/application/vocabulary_quiz_provider.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_repository.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_repository.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz_progress.dart';
import 'package:nihongo_daily/features/quiz/presentation/vocabulary_quiz_screen.dart';
import 'package:nihongo_daily/features/settings/application/preview_preferences.dart';

const _ownerId = '10000000-0000-4000-8000-000000000001';
const _otherOwner = '20000000-0000-4000-8000-000000000002';

const _entries = [
  VocabularyQuizEntry(
    id: '17745f5e-9f28-59ac-8e19-6935ae77363b',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '私',
    reading: 'わたし',
    meaningVi: 'tôi',
    isActive: true,
  ),
  VocabularyQuizEntry(
    id: '1ca82497-f4a7-5d55-9085-b0f6bddda015',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '学生',
    reading: 'がくせい',
    meaningVi: 'học sinh; sinh viên',
    isActive: true,
  ),
  VocabularyQuizEntry(
    id: 'ea196360-05d4-5be9-8aa4-1c96d9dbf4ea',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '先生',
    reading: 'せんせい',
    meaningVi: 'giáo viên',
    isActive: true,
  ),
  VocabularyQuizEntry(
    id: 'ee2c390b-6b01-561a-892e-3d8c9e45c670',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '友達',
    reading: 'ともだち',
    meaningVi: 'bạn bè',
    isActive: true,
  ),
];

final class _MemoryQuizAttemptJournal implements VocabularyQuizAttemptJournal {
  final records = <String, Map<String, VocabularyQuizAttempt>>{};
  bool failLoad = false;

  @override
  Future<void> enqueue(String ownerId, VocabularyQuizAttempt attempt) async {
    records.putIfAbsent(ownerId, () => {})[attempt.eventId] = attempt;
  }

  @override
  Future<List<VocabularyQuizAttempt>> loadPending(String ownerId) async {
    if (failLoad) throw StateError('private-token-detail');
    return List.unmodifiable(
      records[ownerId]?.values ?? const <VocabularyQuizAttempt>[],
    );
  }

  @override
  Future<void> acknowledge(String ownerId, String eventId) async {
    records[ownerId]?.remove(eventId);
  }

  @override
  Future<void> close() async {}
}

class _MemoryQuizRepository implements VocabularyQuizRepository {
  _MemoryQuizRepository(this.loader);

  final Future<List<VocabularyQuizEntry>> Function(String) loader;
  final requestedLevels = <String>[];

  @override
  Future<List<VocabularyQuizEntry>> load(String level) {
    requestedLevels.add(level);
    return loader(level);
  }
}

String _eventId(int index) =>
    '00000000-0000-4000-8000-${index.toString().padLeft(12, '0')}';

VocabularyQuizAttempt _pendingAttempt(int event) {
  final round = const VocabularyQuizBuilder().build(
    level: 'N5',
    entries: _entries,
  );
  return VocabularyQuizAttempt(
    eventId: _eventId(event),
    level: 'N5',
    completedAt: DateTime.utc(2026, 11, 30, 2, event % 60),
    answers: [
      for (var index = 0; index < round.questions.length; index++)
        VocabularyQuizAttemptAnswer(
          itemId: round.questions[index].sourceId,
          contentVersion: round.questions[index].contentVersion,
          choiceIds: [
            for (final option in round.questions[index].options) option.id,
          ],
          selectedOptionId: index == 0
              ? round.questions[index].options
                    .firstWhere(
                      (option) =>
                          option.id != round.questions[index].correctOptionId,
                    )
                    .id
              : round.questions[index].correctOptionId,
        ),
    ],
  );
}

Map<String, Object?> _receiptFor(
  Map<String, Object?> request, {
  int correctCount = 3,
}) => {
  'format_version': 'nd-quiz-attempt-result-1',
  'event_id': request['event_id'],
  'level': request['level'],
  'completed_at': request['completed_at'],
  'answer_count': (request['answers'] as List).length,
  'correct_count': correctCount,
};

Future<ProviderContainer> _mount(
  WidgetTester tester,
  _MemoryQuizRepository repository, {
  PreviewLevel level = PreviewLevel.n5,
  Size size = const Size(800, 900),
  CapturedReadyQuizSession? readySession,
  String Function()? eventIdGenerator,
  DateTime Function()? clock,
  VocabularyQuizAttemptJournal? journalOverride,
  CapturedVocabularyQuizTarget? target,
  bool invalidTarget = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final journal = journalOverride ?? _MemoryQuizAttemptJournal();
  CapturedVocabularyQuizAttemptRepository attemptFactory(
    CapturedReadyQuizSession session,
  ) => CapturedVocabularyQuizAttemptRepository(
    captureSession: () => session,
    journal: journal,
  );
  final container = ProviderContainer(
    overrides: [
      vocabularyQuizRepositoryProvider.overrideWithValue(repository),
      vocabularyQuizAttemptRepositoryFactoryProvider.overrideWithValue(
        attemptFactory,
      ),
      if (readySession != null)
        capturedReadyQuizSessionProvider.overrideWithValue(readySession),
      if (eventIdGenerator != null)
        vocabularyQuizAttemptIdGeneratorProvider.overrideWithValue(
          eventIdGenerator,
        ),
      if (clock != null)
        vocabularyQuizAttemptClockProvider.overrideWithValue(clock),
    ],
  );
  container.read(previewLevelProvider.notifier).state = level;
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: VocabularyQuizScreen(
            target: target,
            invalidTarget: invalidTarget,
          ),
        ),
      ),
    ),
  );
  return container;
}

Future<void> _completeRound(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('quiz-option-がくせい')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('quiz-next')));
  await tester.pumpAndSettle();

  final remainingReadings = ['がくせい', 'せんせい', 'ともだち'];
  for (var index = 0; index < remainingReadings.length; index++) {
    await tester.tap(
      find.byKey(Key('quiz-option-${remainingReadings[index]}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quiz-next')));
    if (index == remainingReadings.length - 1) {
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
  }
}

void main() {
  testWidgets(
    'answers the first question and keeps the default no-session result local',
    (tester) async {
      final repository = _MemoryQuizRepository((_) async => _entries);
      await _mount(tester, repository);
      await tester.pumpAndSettle();

      expect(find.text('私'), findsOneWidget);
      await tester.tap(find.byKey(const Key('quiz-option-がくせい')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa chính xác.'), findsOneWidget);
      expect(find.text('Cách đọc theo bài gốc: わたし'), findsOneWidget);
      expect(find.textContaining('Không tự thay đổi SRS'), findsOneWidget);

      await tester.tap(find.byKey(const Key('quiz-next')));
      await tester.pumpAndSettle();
      expect(find.text('学生'), findsOneWidget);

      for (final reading in ['がくせい', 'せんせい', 'ともだち']) {
        await tester.tap(find.byKey(Key('quiz-option-$reading')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quiz-next')));
        await tester.pumpAndSettle();
      }

      expect(find.text('Điểm tạm thời: 3/4'), findsOneWidget);
      expect(find.text('Cần ôn lại'), findsOneWidget);
      expect(find.textContaining('わたし · tôi'), findsOneWidget);
      expect(find.byKey(const Key('quiz-save-message')), findsOneWidget);
      expect(find.byKey(const Key('pending-quiz-panel')), findsNothing);
      expect(find.byKey(const Key('quiz-saved-receipt')), findsNothing);
      expect(find.byKey(const Key('quiz-save-retry')), findsNothing);
    },
  );

  testWidgets(
    'submits one complete attempt and shows only the server receipt',
    (tester) async {
      final requests = <Map<String, Object?>>[];
      final readySession = CapturedReadyQuizSession(
        ownerId: _ownerId,
        generation: 4,
        isCurrent: (ownerId, generation) =>
            ownerId == _ownerId && generation == 4,
        rpc: (functionName, parameters) async {
          expect(functionName, 'submit_vocabulary_quiz_attempt');
          expect(parameters.keys.toSet(), {'p_request'});
          final request = Map<String, Object?>.from(
            parameters['p_request']! as Map,
          );
          requests.add(request);
          return _receiptFor(request);
        },
      );
      await _mount(
        tester,
        _MemoryQuizRepository((_) async => _entries),
        readySession: readySession,
        eventIdGenerator: () => _eventId(90),
        clock: () => DateTime.utc(2026, 11, 29, 16),
      );
      await tester.pumpAndSettle();

      await _completeRound(tester);
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      final request = requests.single;
      expect(request.keys.toSet(), {
        'format_version',
        'event_id',
        'level',
        'completed_at',
        'answers',
      });
      expect(request['event_id'], _eventId(90));
      expect(request['level'], 'N5');
      expect(request['completed_at'], '2026-11-29T16:00:00.000Z');
      expect(request.containsKey('user_id'), isFalse);
      expect(request.containsKey('score'), isFalse);
      expect(find.text('Đã lưu vào tài khoản: 3/4 câu đúng.'), findsOneWidget);
      expect(find.byKey(const Key('quiz-saved-receipt')), findsOneWidget);
      expect(find.byKey(const Key('quiz-save-retry')), findsNothing);
    },
  );

  testWidgets('explicit retry reuses the exact event ID and request payload', (
    tester,
  ) async {
    final requests = <Map<String, Object?>>[];
    final readySession = CapturedReadyQuizSession(
      ownerId: _ownerId,
      generation: 5,
      isCurrent: (ownerId, generation) =>
          ownerId == _ownerId && generation == 5,
      rpc: (functionName, parameters) async {
        final request = Map<String, Object?>.from(
          parameters['p_request']! as Map,
        );
        requests.add(request);
        if (requests.length == 1) {
          throw StateError('private-token-detail');
        }
        return _receiptFor(request);
      },
    );
    await _mount(
      tester,
      _MemoryQuizRepository((_) async => _entries),
      readySession: readySession,
      eventIdGenerator: () => _eventId(91),
      clock: () => DateTime.utc(2026, 11, 29, 16, 1),
    );
    await tester.pumpAndSettle();

    await _completeRound(tester);
    await tester.pumpAndSettle();

    expect(requests, hasLength(1));
    expect(find.textContaining('Không thể kết nối'), findsOneWidget);
    expect(find.textContaining('private-token-detail'), findsNothing);
    expect(find.byKey(const Key('quiz-save-retry')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quiz-save-retry')));
    await tester.pumpAndSettle();

    expect(requests, hasLength(2));
    expect(requests[1], equals(requests[0]));
    expect(requests[1]['event_id'], _eventId(91));
    expect(find.byKey(const Key('quiz-saved-receipt')), findsOneWidget);
  });

  testWidgets('late receipt after account generation change is discarded', (
    tester,
  ) async {
    final response = Completer<Object?>();
    var current = true;
    Map<String, Object?>? capturedRequest;
    final readySession = CapturedReadyQuizSession(
      ownerId: _ownerId,
      generation: 6,
      isCurrent: (ownerId, generation) =>
          current && ownerId == _ownerId && generation == 6,
      rpc: (functionName, parameters) {
        capturedRequest = Map<String, Object?>.from(
          parameters['p_request']! as Map,
        );
        return response.future;
      },
    );
    await _mount(
      tester,
      _MemoryQuizRepository((_) async => _entries),
      readySession: readySession,
      eventIdGenerator: () => _eventId(92),
      clock: () => DateTime.utc(2026, 11, 29, 16, 2),
    );
    await tester.pumpAndSettle();

    await _completeRound(tester);
    await tester.pump();

    expect(find.byKey(const Key('quiz-save-progress')), findsOneWidget);
    current = false;
    response.complete(_receiptFor(capturedRequest!));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('quiz-saved-receipt')), findsNothing);
    expect(find.textContaining('Phiên đăng nhập đã thay đổi'), findsOneWidget);
    expect(find.byKey(const Key('quiz-save-retry')), findsNothing);
  });

  testWidgets('shows a loading state while bundled content is resolving', (
    tester,
  ) async {
    final completer = Completer<List<VocabularyQuizEntry>>();
    final repository = _MemoryQuizRepository((_) => completer.future);
    await _mount(tester, repository);
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Đang tải câu hỏi…'), findsOneWidget);
    expect(find.byKey(const Key('quiz-question-expression')), findsNothing);

    completer.complete(_entries);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quiz-question-expression')), findsOneWidget);
  });

  testWidgets('redacts load failures and retries the same selected level', (
    tester,
  ) async {
    var attempts = 0;
    final repository = _MemoryQuizRepository((_) async {
      attempts++;
      if (attempts == 1) throw StateError('private-token-detail');
      return _entries;
    });
    await _mount(tester, repository);
    await tester.pumpAndSettle();

    expect(find.textContaining('Không tải được câu hỏi'), findsOneWidget);
    expect(find.textContaining('private-token-detail'), findsNothing);
    await tester.tap(find.byKey(const Key('quiz-retry')));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byKey(const Key('quiz-question-expression')), findsOneWidget);
    expect(repository.requestedLevels, ['N5', 'N5']);
  });

  testWidgets('shows N4 unavailable without falling back to N5', (
    tester,
  ) async {
    final repository = _MemoryQuizRepository((level) async {
      if (level == 'N4') throw QuizContentUnavailable(level);
      return _entries;
    });
    final container = await _mount(tester, repository);
    await tester.pumpAndSettle();

    container.read(previewLevelProvider.notifier).state = PreviewLevel.n4;
    await tester.pumpAndSettle();

    expect(find.textContaining('N4 chưa được tích hợp'), findsOneWidget);
    expect(repository.requestedLevels, ['N5', 'N4']);
  });

  testWidgets('shows an empty state when no Kanji prompt is eligible', (
    tester,
  ) async {
    final repository = _MemoryQuizRepository(
      (_) async => [
        const VocabularyQuizEntry(
          id: '17745f5e-9f28-59ac-8e19-6935ae77363b',
          jlptLevel: 'N5',
          contentVersion: 1,
          expression: 'かな',
          reading: 'かな',
          meaningVi: 'kana',
          isActive: true,
        ),
      ],
    );
    await _mount(tester, repository);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quiz-empty')), findsOneWidget);
  });

  testWidgets(
    'shows insufficient content when fewer than four readings exist',
    (tester) async {
      final repository = _MemoryQuizRepository(
        (_) async => [
          _entries[0],
          _entries[1],
          _entries[2],
          const VocabularyQuizEntry(
            id: 'b1f64e62-8d5b-4b4a-a4d4-77f7e16d3d61',
            jlptLevel: 'N5',
            contentVersion: 1,
            expression: '友達',
            reading: 'がくせい',
            meaningVi: 'bạn bè',
            isActive: true,
          ),
        ],
      );
      await _mount(tester, repository);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quiz-insufficient')), findsOneWidget);
    },
  );

  testWidgets('keeps the quiz usable at 320px and 200 percent text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = _MemoryQuizRepository((_) async => _entries);
    await _mount(tester, repository, size: const Size(320, 640));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quiz-question-expression')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'shows only the captured owner pending attempts and acknowledges a validated retry',
    (tester) async {
      final journal = _MemoryQuizAttemptJournal();
      final ownerAttempt = _pendingAttempt(101);
      final otherAttempt = _pendingAttempt(102);
      journal.records[_ownerId] = {ownerAttempt.eventId: ownerAttempt};
      journal.records[_otherOwner] = {otherAttempt.eventId: otherAttempt};

      final requests = <Map<String, Object?>>[];
      final readySession = CapturedReadyQuizSession(
        ownerId: _ownerId,
        generation: 8,
        isCurrent: (ownerId, generation) =>
            ownerId == _ownerId && generation == 8,
        rpc: (functionName, parameters) async {
          expect(functionName, 'submit_vocabulary_quiz_attempt');
          final request = Map<String, Object?>.from(
            parameters['p_request']! as Map,
          );
          requests.add(request);
          return _receiptFor(request);
        },
      );
      await _mount(
        tester,
        _MemoryQuizRepository((_) async => _entries),
        readySession: readySession,
        journalOverride: journal,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pending-quiz-panel')), findsOneWidget);
      expect(find.text('1 lượt kiểm tra đang chờ đồng bộ'), findsOneWidget);
      expect(
        find.byKey(Key('pending-quiz-retry-${ownerAttempt.eventId}')),
        findsOneWidget,
      );
      expect(
        find.byKey(Key('pending-quiz-retry-${otherAttempt.eventId}')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(Key('pending-quiz-retry-${ownerAttempt.eventId}')),
      );
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      expect(requests.single, equals(ownerAttempt.toJson()));
      expect(journal.records[_ownerId], isEmpty);
      expect(
        journal.records[_otherOwner]?[otherAttempt.eventId],
        same(otherAttempt),
      );
      expect(find.text('Đã đồng bộ N5: 3/4 câu đúng.'), findsOneWidget);
      expect(find.byKey(const Key('pending-quiz-empty')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'transient pending retry preserves the exact event and request payload',
    (tester) async {
      final journal = _MemoryQuizAttemptJournal();
      final attempt = _pendingAttempt(103);
      journal.records[_ownerId] = {attempt.eventId: attempt};
      final requests = <Map<String, Object?>>[];
      final readySession = CapturedReadyQuizSession(
        ownerId: _ownerId,
        generation: 9,
        isCurrent: (ownerId, generation) =>
            ownerId == _ownerId && generation == 9,
        rpc: (functionName, parameters) async {
          final request = Map<String, Object?>.from(
            parameters['p_request']! as Map,
          );
          requests.add(request);
          if (requests.length == 1) {
            throw StateError('private-token-detail');
          }
          return _receiptFor(request);
        },
      );
      await _mount(
        tester,
        _MemoryQuizRepository((_) async => _entries),
        readySession: readySession,
        journalOverride: journal,
      );
      await tester.pumpAndSettle();

      final retry = find.byKey(Key('pending-quiz-retry-${attempt.eventId}'));
      await tester.tap(retry);
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      expect(
        find.text('Không thể kết nối để đồng bộ kết quả kiểm tra.'),
        findsOneWidget,
      );
      expect(find.textContaining('private-token-detail'), findsNothing);
      expect(journal.records[_ownerId]?[attempt.eventId], same(attempt));
      expect(retry, findsOneWidget);

      await tester.tap(retry);
      await tester.pumpAndSettle();

      expect(requests, hasLength(2));
      expect(requests[1], equals(requests[0]));
      expect(requests[1]['event_id'], attempt.eventId);
      expect(journal.records[_ownerId], isEmpty);
      expect(find.byKey(const Key('pending-quiz-success')), findsOneWidget);
    },
  );

  testWidgets(
    'late pending response after session change is not acknowledged',
    (tester) async {
      final journal = _MemoryQuizAttemptJournal();
      final attempt = _pendingAttempt(104);
      journal.records[_ownerId] = {attempt.eventId: attempt};
      final response = Completer<Object?>();
      var current = true;
      Map<String, Object?>? capturedRequest;
      final readySession = CapturedReadyQuizSession(
        ownerId: _ownerId,
        generation: 10,
        isCurrent: (ownerId, generation) =>
            current && ownerId == _ownerId && generation == 10,
        rpc: (functionName, parameters) {
          capturedRequest = Map<String, Object?>.from(
            parameters['p_request']! as Map,
          );
          return response.future;
        },
      );
      await _mount(
        tester,
        _MemoryQuizRepository((_) async => _entries),
        readySession: readySession,
        journalOverride: journal,
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(Key('pending-quiz-retry-${attempt.eventId}')),
      );
      await tester.pump();
      expect(find.byKey(Key('pending-quiz-retry-progress')), findsOneWidget);

      current = false;
      response.complete(_receiptFor(capturedRequest!));
      await tester.pumpAndSettle();

      expect(journal.records[_ownerId]?[attempt.eventId], same(attempt));
      expect(find.byKey(const Key('pending-quiz-success')), findsNothing);
      expect(find.byKey(const Key('quiz-saved-receipt')), findsNothing);
    },
  );

  testWidgets('pending journal read failure is redacted and can be retried', (
    tester,
  ) async {
    final journal = _MemoryQuizAttemptJournal()..failLoad = true;
    final readySession = CapturedReadyQuizSession(
      ownerId: _ownerId,
      generation: 11,
      isCurrent: (ownerId, generation) =>
          ownerId == _ownerId && generation == 11,
      rpc: (_, _) async => throw StateError('unexpected-rpc'),
    );
    await _mount(
      tester,
      _MemoryQuizRepository((_) async => _entries),
      readySession: readySession,
      journalOverride: journal,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pending-quiz-load-error')), findsOneWidget);
    expect(find.textContaining('private-token-detail'), findsNothing);
    expect(find.byKey(const Key('pending-quiz-load-retry')), findsOneWidget);

    journal.failLoad = false;
    await tester.tap(find.byKey(const Key('pending-quiz-load-retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pending-quiz-empty')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending recovery panel fits 320px at 200 percent text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final journal = _MemoryQuizAttemptJournal();
    final attempt = _pendingAttempt(105);
    journal.records[_ownerId] = {attempt.eventId: attempt};
    final readySession = CapturedReadyQuizSession(
      ownerId: _ownerId,
      generation: 12,
      isCurrent: (ownerId, generation) =>
          ownerId == _ownerId && generation == 12,
      rpc: (_, _) async => throw StateError('unexpected-rpc'),
    );
    await _mount(
      tester,
      _MemoryQuizRepository((_) async => _entries),
      readySession: readySession,
      journalOverride: journal,
      size: const Size(320, 640),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(Key('pending-quiz-retry-${attempt.eventId}')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'targeted review submits one answer through the captured receipt',
    (tester) async {
      final requests = <Map<String, Object?>>[];
      final readySession = CapturedReadyQuizSession(
        ownerId: _ownerId,
        generation: 4,
        isCurrent: (ownerId, generation) =>
            ownerId == _ownerId && generation == 4,
        rpc: (functionName, parameters) async {
          expect(functionName, 'submit_vocabulary_quiz_attempt');
          final request = Map<String, Object?>.from(
            parameters['p_request']! as Map,
          );
          requests.add(request);
          return _receiptFor(request, correctCount: 1);
        },
      );
      final target = CapturedVocabularyQuizTarget(
        ownerId: _ownerId,
        generation: 4,
        level: 'N5',
        itemId: _entries[1].id,
        isCurrent: () => true,
      );
      await _mount(
        tester,
        _MemoryQuizRepository((level) async => _entries),
        readySession: readySession,
        target: target,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quiz-target-level')), findsOneWidget);
      expect(
        find.text('Cấp độ N5 · một mục từ nội dung hiện hành'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('quiz-level')), findsNothing);
      expect(find.text('学生'), findsOneWidget);
      expect(find.text('私'), findsNothing);

      await tester.tap(find.byKey(const Key('quiz-option-がくせい')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quiz-next')));
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      final answers = requests.single['answers']! as List;
      expect(answers, hasLength(1));
      expect((answers.single as Map)['item_id'], _entries[1].id);
      expect(find.byKey(const Key('quiz-saved-receipt')), findsOneWidget);
      expect(find.byKey(const Key('quiz-next-batch')), findsNothing);
      expect(find.byKey(const Key('quiz-back-to-progress')), findsOneWidget);
    },
  );

  testWidgets('stale target never falls through to the general quiz', (
    tester,
  ) async {
    await _mount(
      tester,
      _MemoryQuizRepository((level) async => _entries),
      target: CapturedVocabularyQuizTarget(
        ownerId: _ownerId,
        generation: 4,
        level: 'N5',
        itemId: 'retired-item',
        isCurrent: () => true,
      ),
      readySession: CapturedReadyQuizSession(
        ownerId: _ownerId,
        generation: 4,
        isCurrent: (ownerId, generation) => true,
        rpc: (name, parameters) async => throw StateError('unexpected rpc'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('quiz-target-unavailable')), findsOneWidget);
    expect(find.byKey(const Key('quiz-question-expression')), findsNothing);
    expect(find.byKey(const Key('quiz-level')), findsNothing);
  });

  testWidgets('invalid route extra does not open the default quiz', (
    tester,
  ) async {
    await _mount(
      tester,
      _MemoryQuizRepository((level) async => _entries),
      invalidTarget: true,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('quiz-target-invalid')), findsOneWidget);
    expect(find.byKey(const Key('quiz-question-expression')), findsNothing);
    expect(find.byKey(const Key('quiz-level')), findsNothing);
  });

}
