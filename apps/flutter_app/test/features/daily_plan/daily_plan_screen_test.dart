import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/daily_plan/application/daily_plan_provider.dart';
import 'package:nihongo_daily/features/daily_plan/data/daily_plan_repository.dart';
import 'package:nihongo_daily/features/daily_plan/domain/daily_plan.dart';
import 'package:nihongo_daily/features/daily_plan/presentation/daily_plan_screen.dart';

Map<String, Object?> planJson() => {
  'plan_date': '2026-10-19',
  'target_minutes': 120,
  'completed_minutes': 145,
  'blocks': <Map<String, Object?>>[
    for (var i = 0; i < DailyPlanArea.values.length; i++)
      {
        'type': DailyPlanArea.values[i].wireName,
        'planned_minutes': [20, 15, 20, 15, 15, 25, 10][i],
        'status': [
          'IN_PROGRESS',
          'DONE',
          'BLOCKED',
          'READY',
          'BLOCKED',
          'BLOCKED',
          'BLOCKED',
        ][i],
        'item_count': [4, 3, 0, 2, 0, 0, 0][i],
      },
  ],
};

final class Gateway implements DailyPlanSessionGateway {
  bool current = true;
  int calls = 0;
  Future<Object?> Function() response = () async => planJson();

  @override
  bool get isCurrent => current;

  @override
  Future<Object?> getDailyPlan(Map<String, Object> parameters) {
    calls++;
    return response();
  }
}

Future<void> mountScreen(
  WidgetTester tester, {
  DailyPlanRepository? repository,
  DailyPlanDate? date,
  Size size = const Size(800, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (repository != null)
          dailyPlanRepositoryProvider.overrideWithValue(repository),
        if (date != null) profileDailyPlanDateProvider.overrideWithValue(date),
      ],
      child: const MaterialApp(home: Scaffold(body: DailyPlanScreen())),
    ),
  );
}

void main() {
  final date = DailyPlanDate('2026-10-19');

  testWidgets('default preview does not invent an account or fetch a plan', (
    tester,
  ) async {
    await mountScreen(tester);
    await tester.pumpAndSettle();
    expect(find.text('Chưa kết nối tài khoản học tập'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('đã hoàn thành'), findsNothing);
  });

  testWidgets(
    'missing profile-local date never falls back to the device clock',
    (tester) async {
      final gateway = Gateway();
      await mountScreen(tester, repository: DailyPlanRepository(gateway));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có ngày kế hoạch từ hồ sơ'), findsOneWidget);
      expect(gateway.calls, 0);
    },
  );

  testWidgets('loading state waits for the captured repository', (
    tester,
  ) async {
    final pending = Completer<Object?>();
    final gateway = Gateway()..response = () => pending.future;
    await mountScreen(
      tester,
      repository: DailyPlanRepository(gateway),
      date: date,
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(planJson());
    await tester.pumpAndSettle();
    expect(find.text('145 / 120 phút đã hoàn thành'), findsOneWidget);
  });

  testWidgets(
    'server plan renders seven blocks and preserves over-target minutes',
    (tester) async {
      final gateway = Gateway();
      await mountScreen(
        tester,
        repository: DailyPlanRepository(gateway),
        date: date,
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Ôn tập SRS',
        'Từ vựng',
        'Kanji',
        'Ngữ pháp',
        'Nghe và đọc',
        'Hội thoại AI',
        'Ôn tập kiểm tra',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('145 / 120 phút đã hoàn thành'), findsOneWidget);
      expect(find.textContaining('Đã vượt mục tiêu 25 phút'), findsOneWidget);
      expect(find.textContaining('Chưa khả dụng'), findsNWidgets(4));
      expect(gateway.calls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('zero-minute server plan shows honest empty progress', (
    tester,
  ) async {
    final gateway = Gateway()
      ..response = () async => planJson()..['completed_minutes'] = 0;
    await mountScreen(
      tester,
      repository: DailyPlanRepository(gateway),
      date: date,
    );
    await tester.pumpAndSettle();
    expect(find.text('0 / 120 phút đã hoàn thành'), findsOneWidget);
    expect(gateway.calls, 1);
  });

  testWidgets('not-found is an empty state, not a fake zero-minute plan', (
    tester,
  ) async {
    final gateway = Gateway()
      ..response = () async => {
        'code': 'NOT_FOUND',
        'message_vi': 'private server detail',
        'retryable': false,
      };
    await mountScreen(
      tester,
      repository: DailyPlanRepository(gateway),
      date: date,
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa có kế hoạch cho ngày này'), findsOneWidget);
    expect(find.textContaining('private server detail'), findsNothing);
    expect(find.textContaining('0 / 120'), findsNothing);
  });

  testWidgets('permanent typed failure is redacted and not retryable', (
    tester,
  ) async {
    final gateway = Gateway()
      ..response = () async => {
        'code': 'VALIDATION_FAILURE',
        'message_vi': 'private server detail',
        'retryable': false,
      };
    await mountScreen(
      tester,
      repository: DailyPlanRepository(gateway),
      date: date,
    );
    await tester.pumpAndSettle();
    expect(find.text('Dữ liệu học tập không hợp lệ.'), findsOneWidget);
    expect(find.textContaining('private server detail'), findsNothing);
    expect(find.text('Thử lại'), findsNothing);
  });

  testWidgets('offline failure is redacted and manual retry can recover', (
    tester,
  ) async {
    var attempts = 0;
    final gateway = Gateway()
      ..response = () async {
        attempts++;
        if (attempts == 1) {
          throw const DailyPlanFailure(
            DailyPlanErrorCode.networkUnavailable,
            retryable: true,
          );
        }
        return planJson();
      };
    await mountScreen(
      tester,
      repository: DailyPlanRepository(gateway),
      date: date,
    );
    await tester.pumpAndSettle();
    expect(find.text('Không có kết nối mạng.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('145 / 120 phút đã hoàn thành'), findsOneWidget);
  });

  testWidgets('late response after session replacement is rejected', (
    tester,
  ) async {
    final pending = Completer<Object?>();
    final gateway = Gateway()..response = () => pending.future;
    await mountScreen(
      tester,
      repository: DailyPlanRepository(gateway),
      date: date,
    );
    await tester.pump();
    gateway.current = false;
    pending.complete(planJson());
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng đăng nhập lại.'), findsOneWidget);
    expect(find.textContaining('145 / 120'), findsNothing);
  });

  testWidgets(
    'revoked repository hides previously loaded progress on rebuild',
    (tester) async {
      final gateway = Gateway();
      final repository = DailyPlanRepository(gateway);
      late StateSetter rebuild;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dailyPlanRepositoryProvider.overrideWithValue(repository),
            profileDailyPlanDateProvider.overrideWithValue(date),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return const DailyPlanScreen();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('145 / 120 phút đã hoàn thành'), findsOneWidget);
      expect(gateway.calls, 1);

      gateway.current = false;
      rebuild(() {});
      await tester.pumpAndSettle();

      expect(find.text('Phiên đăng nhập đã thay đổi'), findsOneWidget);
      expect(find.textContaining('145 / 120'), findsNothing);
      expect(gateway.calls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('320px and 200% text remain usable', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mountScreen(
      tester,
      repository: DailyPlanRepository(Gateway()),
      date: date,
      size: const Size(320, 640),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kế hoạch hằng ngày'), findsOneWidget);
    expect(find.text('Ôn tập kiểm tra'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
