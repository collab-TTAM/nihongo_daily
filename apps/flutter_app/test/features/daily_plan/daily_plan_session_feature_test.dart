// TEST ONLY owner factory/JWT/HTTP fixtures; not hosted Auth or RLS proof.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nihongo_daily/features/daily_plan/application/daily_plan_provider.dart';
import 'package:nihongo_daily/features/daily_plan/application/daily_plan_session_feature.dart';
import 'package:nihongo_daily/features/daily_plan/data/daily_plan_repository.dart';
import 'package:nihongo_daily/features/daily_plan/domain/daily_plan.dart';
import 'package:supabase/supabase.dart';

const _origin = 'https://example.supabase.invalid';
const _key = 'sb_publishable_TEST_ONLY_1234567890';
const _userA = 'a2000000-0000-4000-8000-000000000001';
const _userB = 'a2000000-0000-4000-8000-000000000002';
const _sessionA = 'c2000000-0000-4000-8000-000000000001';
const _sessionB = 'c2000000-0000-4000-8000-000000000002';
final _date = DailyPlanDate('2026-12-01');

String _segment(Object value) =>
    base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

String _token(
  String userId,
  String sessionId,
  DateTime now, {
  int generation = 0,
}) {
  final header = _segment({'alg': 'HS256', 'typ': 'JWT'});
  final payload = _segment({
    'sub': userId,
    'session_id': sessionId,
    'role': 'authenticated',
    'aud': 'authenticated',
    'iss': '$_origin/auth/v1',
    'exp': now.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000,
    'iat': now.millisecondsSinceEpoch ~/ 1000,
    'fixture_generation': generation,
  });
  final signature = _segment('TEST_ONLY_NOT_A_SIGNATURE');
  return '$header.$payload.$signature';
}

Map<String, Object?> _planJson() => {
  'plan_date': _date.value,
  'target_minutes': 120,
  'completed_minutes': 0,
  'blocks': <Map<String, Object?>>[
    for (var i = 0; i < DailyPlanArea.values.length; i++)
      {
        'type': DailyPlanArea.values[i].wireName,
        'planned_minutes': [20, 15, 20, 15, 15, 25, 10][i],
        'status': 'READY',
        'item_count': 1,
      },
  ],
};

void main() {
  late DateTime now;
  late String authUser;
  late String authSession;
  late int tokenGeneration;
  late int generation;
  late bool profileReady;
  late int builderCalls;
  late SupabaseClient sdk;
  late MockClient network;
  late Future<http.Response> Function(http.Request) rpcResponse;
  final requests = <http.Request>[];

  Future<void> login() async {
    await sdk.auth.signInWithPassword(
      email: 'fixture@example.invalid',
      password: 'TEST_ONLY_NOT_A_PASSWORD',
    );
  }

  T createReadySessionAdapter<T>(
    DailyPlanReadySessionAdapterBuilder<T> builder,
  ) {
    if (!profileReady) {
      throw const DailyPlanFailure(DailyPlanErrorCode.unauthorized);
    }
    builderCalls++;
    return builder(sdk, generation, () => profileReady ? generation : -1);
  }

  DailyPlanSessionFeature createFeature() =>
      DailyPlanSessionFeature.fromReadySession(
        createReadySessionAdapter: createReadySessionAdapter,
        profileDate: _date,
        httpClient: network,
        now: () => now,
      );

  DailyPlanSessionFeature createProfileFeature({
    String Function()? profileTimezone,
  }) => DailyPlanSessionFeature.fromReadyProfile(
    createReadySessionAdapter: createReadySessionAdapter,
    profileTimezone: profileTimezone ?? () => 'Asia/Ho_Chi_Minh',
    httpClient: network,
    now: () => now,
  );

  setUp(() {
    now = DateTime.utc(2026, 12, 1);
    authUser = _userA;
    authSession = _sessionA;
    tokenGeneration = 0;
    generation = 7;
    profileReady = false;
    builderCalls = 0;
    requests.clear();
    rpcResponse = (_) async => http.Response(
      jsonEncode(_planJson()),
      200,
      headers: {'content-type': 'application/json'},
    );
    network = MockClient((request) async {
      if (request.url.path == '/auth/v1/token') {
        return http.Response(
          jsonEncode({
            'access_token': _token(
              authUser,
              authSession,
              now,
              generation: tokenGeneration,
            ),
            'refresh_token': 'TEST_ONLY_REFRESH_TOKEN',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': authUser,
              'aud': 'authenticated',
              'role': 'authenticated',
              'created_at': '2026-12-01T00:00:00Z',
              'app_metadata': <String, Object>{},
              'user_metadata': <String, Object>{},
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/auth/v1/logout') {
        return http.Response('', 204);
      }
      requests.add(request);
      return rpcResponse(request);
    });
    sdk = SupabaseClient(
      _origin,
      _key,
      httpClient: network,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });

  tearDown(() async {
    await sdk.dispose();
    network.close();
  });

  test(
    'ready-session factory rejects composition before profile readiness',
    () async {
      await login();

      expect(
        createFeature,
        throwsA(
          isA<DailyPlanFailure>().having(
            (failure) => failure.code,
            'code',
            DailyPlanErrorCode.unauthorized,
          ),
        ),
      );
      expect(builderCalls, 0);
      expect(requests, isEmpty);

      profileReady = true;
      final feature = createFeature();
      expect(builderCalls, 1);
      expect(feature.isCurrent, isTrue);
      feature.dispose();
      // Disposing the feature must not sign out or close its borrowed SDK owner.
      expect(sdk.auth.currentSession, isNotNull);
    },
  );

  test(
    'ready profile timezone is read only after owner readiness',
    () async {
      now = DateTime.utc(2026, 12, 1, 17);
      await login();
      var timezoneReads = 0;
      DailyPlanSessionFeature create() => createProfileFeature(
        profileTimezone: () {
          timezoneReads++;
          return 'Asia/Ho_Chi_Minh';
        },
      );

      expect(
        create,
        throwsA(
          isA<DailyPlanFailure>().having(
            (failure) => failure.code,
            'code',
            DailyPlanErrorCode.unauthorized,
          ),
        ),
      );
      expect(timezoneReads, 0);
      expect(builderCalls, 0);

      profileReady = true;
      final feature = create();
      expect(timezoneReads, 1);
      expect(feature.profileDate.value, '2026-12-02');
      expect(builderCalls, 1);
      feature.dispose();
    },
  );

  test(
    'unknown ready profile timezone fails closed before any RPC',
    () async {
      now = DateTime.utc(2026, 12, 1, 17);
      await login();
      profileReady = true;

      expect(
        () => createProfileFeature(profileTimezone: () => 'Mars/Olympus'),
        throwsFormatException,
      );
      expect(requests, isEmpty);
      expect(builderCalls, 1);
    },
  );

  testWidgets(
    'ready owner installs repository and profile date into its subtree',
    (tester) async {
      await login();
      profileReady = true;
      final feature = createFeature();

      late ProviderContainer container;
      await tester.pumpWidget(
        feature.wrap(
          Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(
        container.read(dailyPlanRepositoryProvider),
        same(feature.repository),
      );
      expect(container.read(profileDailyPlanDateProvider), _date);
      expect(requests, isEmpty);
      feature.dispose();
      expect(sdk.auth.currentSession, isNotNull);
    },
  );

  test(
    'ready owner loads a plan through the captured session gateway',
    () async {
      await login();
      profileReady = true;
      final feature = createFeature();
      final container = ProviderContainer(
        overrides: [
          dailyPlanRepositoryProvider.overrideWithValue(feature.repository),
          profileDailyPlanDateProvider.overrideWithValue(feature.profileDate),
        ],
      );

      try {
        final plan = await container
            .read(dailyPlanProvider.future)
            .timeout(const Duration(seconds: 5));
        expect(plan.date.value, _date.value);
        expect(plan.completedMinutes, 0);
        expect(requests, hasLength(1));
        expect(requests.single.url.path, '/rest/v1/rpc/get_daily_plan');
        expect(
          requests.single.headers['authorization'],
          'Bearer ${_token(_userA, _sessionA, now)}',
        );
        expect(jsonDecode(requests.single.body), {
          'p_request': {'date': _date.value},
        });
      } finally {
        container.dispose();
        feature.dispose();
      }
      expect(sdk.auth.currentSession, isNotNull);
    },
  );

  test('account replacement revokes the feature capability', () async {
    await login();
    profileReady = true;
    final feature = createFeature();

    await sdk.auth.signOut(scope: SignOutScope.local);
    authUser = _userB;
    authSession = _sessionB;
    tokenGeneration = 0;
    generation++;
    await login();

    expect(feature.isCurrent, isFalse);
    await expectLater(
      feature.repository.load(_date),
      throwsA(
        isA<DailyPlanFailure>().having(
          (failure) => failure.code,
          'code',
          DailyPlanErrorCode.unauthorized,
        ),
      ),
    );
    expect(requests, isEmpty);
    feature.dispose();
    expect(sdk.auth.currentSession, isNotNull);
  });

  test('logout revokes the feature capability without a stale RPC', () async {
    await login();
    profileReady = true;
    final feature = createFeature();

    await sdk.auth.signOut(scope: SignOutScope.local);

    expect(feature.isCurrent, isFalse);
    await expectLater(
      feature.repository.load(_date),
      throwsA(
        isA<DailyPlanFailure>().having(
          (failure) => failure.code,
          'code',
          DailyPlanErrorCode.unauthorized,
        ),
      ),
    );
    expect(requests, isEmpty);
    feature.dispose();
  });
}
