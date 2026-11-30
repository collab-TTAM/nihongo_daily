import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/daily_plan/data/daily_plan_repository.dart';
import 'package:nihongo_daily/features/daily_plan/domain/daily_plan.dart';
import 'package:nihongo_daily/features/daily_plan/presentation/study_session_recorder.dart';
import 'package:nihongo_daily/shared/widgets/page_body.dart';

Map<String, Object?> planJson() => {
  'plan_date': '2026-10-19',
  'target_minutes': 120,
  'completed_minutes': 15,
  'blocks': <Map<String, Object?>>[
    for (var i = 0; i < DailyPlanArea.values.length; i++)
      {
        'type': DailyPlanArea.values[i].wireName,
        'planned_minutes': [20, 15, 20, 15, 15, 25, 10][i],
        'status': i == 0 ? 'BLOCKED' : 'READY',
        'item_count': i == 0 ? 0 : 1,
      },
  ],
};

final class FakeClock implements StudySessionClock {
  @override
  Duration elapsed = Duration.zero;
  bool running = false;

  @override
  void start() => running = true;

  @override
  void stop() => running = false;
}

final class WritableGateway implements DailyPlanStudySessionGateway {
  bool current = true;
  final sent = <Map<String, Object>>[];
  Future<Object?> Function() submitResult = () async => planJson();

  @override
  bool get isCurrent => current;

  @override
  Future<Object?> getDailyPlan(Map<String, Object> parameters) async =>
      planJson();

  @override
  Future<Object?> submitStudySession(Map<String, Object> parameters) {
    sent.add(parameters);
    return submitResult();
  }
}

final class ReadOnlyGateway implements DailyPlanSessionGateway {
  @override
  bool get isCurrent => true;

  @override
  Future<Object?> getDailyPlan(Map<String, Object> parameters) async =>
      planJson();
}

Future<void> mountRecorder(
  WidgetTester tester, {
  required DailyPlanRepository repository,
  required FakeClock clock,
  required DateTime Function() nowUtc,
  required String Function() eventIdGenerator,
  List<DailyPlanArea> availableAreas = const [DailyPlanArea.vocabulary],
  Size size = const Size(800, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: PageBody(
            children: [
              DailyPlanSessionRecorder(
                repository: repository,
                date: DailyPlanDate('2026-10-19'),
                availableAreas: availableAreas,
                clockFactory: () => clock,
                nowUtc: nowUtc,
                eventIdGenerator: eventIdGenerator,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  const eventId = 'e1400000-0000-4000-8000-000000000001';

  testWidgets('read-only gateway cannot start or submit a study session', (
    tester,
  ) async {
    final clock = FakeClock();
    await mountRecorder(
      tester,
      repository: DailyPlanRepository(ReadOnlyGateway()),
      clock: clock,
      nowUtc: () => DateTime.utc(2026, 10, 19),
      eventIdGenerator: () => eventId,
    );
    expect(find.text('Ghi nhận buổi học chưa được kết nối'), findsOneWidget);
    expect(find.text('Bắt đầu học'), findsNothing);
    expect(clock.running, isFalse);
  });

  testWidgets(
    'successful timer submits one immutable event and waits for server confirmation',
    (tester) async {
      final gateway = WritableGateway();
      final response = Completer<Object?>();
      gateway.submitResult = () => response.future;
      final clock = FakeClock();
      var now = DateTime.utc(2026, 10, 19, 7);
      await mountRecorder(
        tester,
        repository: DailyPlanRepository(gateway),
        clock: clock,
        nowUtc: () => now,
        eventIdGenerator: () => eventId,
      );

      expect(find.text('Bắt đầu học'), findsOneWidget);
      await tester.tap(find.text('Bắt đầu học'));
      await tester.pump();
      expect(find.text('Đang học: Từ vựng'), findsOneWidget);
      expect(find.text('00:00:00'), findsOneWidget);
      expect(gateway.sent, isEmpty);

      clock.elapsed = const Duration(minutes: 1);
      now = now.add(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Kết thúc & lưu'));
      await tester.pump();
      expect(find.text('Đang chờ máy chủ xác nhận...'), findsOneWidget);
      expect(
        find.text('Máy chủ đã xác nhận buổi học. Đang tải lại kế hoạch.'),
        findsNothing,
      );
      response.complete(planJson());
      await tester.pumpAndSettle();

      expect(gateway.sent, [
        {
          'p_request': {
            'client_event_id': eventId,
            'plan_date': '2026-10-19',
            'session_type': 'VOCABULARY',
            'started_at': '2026-10-19T07:00:00.000Z',
            'ended_at': '2026-10-19T07:01:00.000Z',
          },
        },
      ]);
      expect(
        find.text('Máy chủ đã xác nhận buổi học. Đang tải lại kế hoạch.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'manual retry reuses the exact immutable event after network failure',
    (tester) async {
      final gateway = WritableGateway();
      var attempts = 0;
      gateway.submitResult = () async {
        attempts++;
        if (attempts == 1) {
          throw const DailyPlanFailure(
            DailyPlanErrorCode.networkUnavailable,
            retryable: true,
          );
        }
        return planJson();
      };
      final clock = FakeClock();
      var now = DateTime.utc(2026, 10, 19, 7);
      await mountRecorder(
        tester,
        repository: DailyPlanRepository(gateway),
        clock: clock,
        nowUtc: () => now,
        eventIdGenerator: () => eventId,
      );

      await tester.tap(find.text('Bắt đầu học'));
      await tester.pump();
      clock.elapsed = const Duration(minutes: 2);
      now = now.add(const Duration(minutes: 2));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Kết thúc & lưu'));
      await tester.pumpAndSettle();

      expect(find.text('Không có kết nối mạng.'), findsOneWidget);
      expect(find.text('Thử gửi lại'), findsOneWidget);
      final original = gateway.sent.single;
      await tester.tap(find.text('Thử gửi lại'));
      await tester.pumpAndSettle();
      expect(gateway.sent, [original, original]);
      expect(attempts, 2);
    },
  );

  testWidgets(
    'finish remains disabled before the minimum one-minute interval',
    (tester) async {
      final gateway = WritableGateway();
      final clock = FakeClock();
      var now = DateTime.utc(2026, 10, 19, 7);
      await mountRecorder(
        tester,
        repository: DailyPlanRepository(gateway),
        clock: clock,
        nowUtc: () => now,
        eventIdGenerator: () => eventId,
      );
      await tester.tap(find.text('Bắt đầu học'));
      await tester.pump();
      clock.elapsed = const Duration(seconds: 59);
      now = now.add(const Duration(seconds: 59));
      await tester.pump(const Duration(seconds: 1));
      final finishButton = find.ancestor(
        of: find.text('Kết thúc & lưu'),
        matching: find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        ),
      );
      expect(finishButton, findsOneWidget);
      final finish = tester.widget<ButtonStyleButton>(finishButton);
      expect(finish.onPressed, isNull);
      expect(gateway.sent, isEmpty);
    },
  );

  testWidgets('session replacement stops timer before any dispatch', (
    tester,
  ) async {
    final gateway = WritableGateway();
    final clock = FakeClock();
    var now = DateTime.utc(2026, 10, 19, 7);
    await mountRecorder(
      tester,
      repository: DailyPlanRepository(gateway),
      clock: clock,
      nowUtc: () => now,
      eventIdGenerator: () => eventId,
    );
    await tester.tap(find.text('Bắt đầu học'));
    await tester.pump();
    gateway.current = false;
    clock.elapsed = const Duration(minutes: 1);
    now = now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Phiên đăng nhập đã thay đổi'), findsOneWidget);
    expect(gateway.sent, isEmpty);
    expect(clock.running, isFalse);
  });

  testWidgets('blocked-only plan has no study-session action', (tester) async {
    final gateway = WritableGateway();
    await mountRecorder(
      tester,
      repository: DailyPlanRepository(gateway),
      clock: FakeClock(),
      nowUtc: () => DateTime.utc(2026, 10, 19),
      eventIdGenerator: () => eventId,
      availableAreas: const [],
    );
    expect(find.text('Chưa có phần học khả dụng'), findsOneWidget);
    expect(find.text('Bắt đầu học'), findsNothing);
  });

  testWidgets('wall-clock jump is rejected before the RPC', (tester) async {
    final gateway = WritableGateway();
    final clock = FakeClock();
    var now = DateTime.utc(2026, 10, 19, 7);
    await mountRecorder(
      tester,
      repository: DailyPlanRepository(gateway),
      clock: clock,
      nowUtc: () => now,
      eventIdGenerator: () => eventId,
    );
    await tester.tap(find.text('Bắt đầu học'));
    await tester.pump();
    clock.elapsed = const Duration(minutes: 1);
    now = now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Kết thúc & lưu'));
    await tester.pump();
    expect(
      find.text('Thời gian hệ thống không nhất quán. Buổi học chưa được gửi.'),
      findsOneWidget,
    );
    expect(gateway.sent, isEmpty);
  });

  testWidgets('320px and 200 percent text remain usable', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mountRecorder(
      tester,
      repository: DailyPlanRepository(WritableGateway()),
      clock: FakeClock(),
      nowUtc: () => DateTime.utc(2026, 10, 19),
      eventIdGenerator: () => eventId,
      size: const Size(320, 640),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Ghi nhận buổi học'), findsOneWidget);
    await tester.ensureVisible(find.text('Bắt đầu học'));
    await tester.pumpAndSettle();
    expect(find.text('Bắt đầu học'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
