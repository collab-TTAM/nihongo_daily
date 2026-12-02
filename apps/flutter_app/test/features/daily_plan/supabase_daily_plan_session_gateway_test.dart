// TEST ONLY Auth/JWT/HTTP fixtures. This does not prove hosted JWT or RLS.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nihongo_daily/features/daily_plan/data/daily_plan_repository.dart';
import 'package:nihongo_daily/features/daily_plan/data/supabase_daily_plan_session_gateway.dart';
import 'package:nihongo_daily/features/daily_plan/domain/completed_study_session.dart';
import 'package:nihongo_daily/features/daily_plan/domain/daily_plan.dart';
import 'package:supabase/supabase.dart';

const origin = 'https://example.supabase.invalid';
const key = 'sb_publishable_TEST_ONLY_1234567890';
const a = 'a1000000-0000-4000-8000-000000000001';
const b = 'a1000000-0000-4000-8000-000000000002';
const sidA = 'c1000000-0000-4000-8000-000000000001';
const sidB = 'c1000000-0000-4000-8000-000000000002';

String _segment(Object value) =>
    base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

String _token(
  String user,
  String session,
  DateTime now, {
  String role = 'authenticated',
  int generation = 0,
}) {
  final header = _segment({'alg': 'HS256', 'typ': 'JWT'});
  final payload = _segment({
    'sub': user,
    'session_id': session,
    'role': role,
    'aud': 'authenticated',
    'iss': '$origin/auth/v1',
    'exp': now.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000,
    'iat': now.millisecondsSinceEpoch ~/ 1000,
    'fixture_generation': generation,
  });
  final signature = _segment('TEST_ONLY_NOT_A_SIGNATURE');
  return '$header.$payload.$signature';
}

void main() {
  late DateTime now;
  late String authUser;
  late String authSession;
  late int tokenGeneration;
  late int generation;
  late SupabaseClient sdk;
  late MockClient network;
  late Future<http.Response> Function(http.Request) rpcResponse;
  final requests = <http.Request>[];

  Future<void> login() async {
    await sdk.auth.signInWithPassword(
      email: 'fixture@example.invalid',
      password: 'TEST_ONLY_NOT_A_PASSWORD',
    );
    await Future<void>.delayed(Duration.zero);
  }

  SupabaseDailyPlanSessionGateway gateway({
    Duration timeout = const Duration(seconds: 5),
  }) => SupabaseDailyPlanSessionGateway(
    client: sdk,
    capturedGeneration: generation,
    currentGeneration: () => generation,
    httpClient: network,
    now: () => now,
    requestTimeout: timeout,
  );

  setUp(() {
    now = DateTime.utc(2026, 12, 1);
    authUser = a;
    authSession = sidA;
    tokenGeneration = 0;
    generation = 7;
    requests.clear();
    rpcResponse = (_) async => http.Response(
      jsonEncode({'ok': true}),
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
      origin,
      key,
      httpClient: network,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });

  tearDown(() async {
    await sdk.dispose();
    network.close();
  });

  test(
    'get_daily_plan uses the captured bearer and fixed RPC request',
    () async {
      await login();
      final capability = gateway();

      final result = await capability.getDailyPlan({
        'p_request': {'date': '2026-12-01'},
      });

      expect(result, {'ok': true});
      expect(requests, hasLength(1));
      expect(requests.single.url.path, '/rest/v1/rpc/get_daily_plan');
      expect(requests.single.method, 'POST');
      expect(
        requests.single.headers['authorization'],
        'Bearer ${_token(a, sidA, now)}',
      );
      expect(requests.single.headers['apikey'], key);
      expect(jsonDecode(requests.single.body), {
        'p_request': {'date': '2026-12-01'},
      });
      capability.dispose();
    },
  );

  test(
    'submit_study_session sends only the immutable five-field request',
    () async {
      await login();
      final capability = gateway();
      final event = CompletedStudySession(
        clientEventId: 'd1000000-0000-4000-8000-000000000001',
        date: DailyPlanDate('2026-12-01'),
        area: DailyPlanArea.vocabulary,
        startedAt: DateTime.utc(2026, 12, 1),
        endedAt: DateTime.utc(2026, 12, 1, 0, 2),
      );

      await capability.submitStudySession({'p_request': event.toJson()});

      expect(requests.single.url.path, '/rest/v1/rpc/submit_study_session');
      expect(jsonDecode(requests.single.body), {'p_request': event.toJson()});
      capability.dispose();
    },
  );

  test(
    'rejects owner fields and other request shapes before dispatch',
    () async {
      await login();
      final capability = gateway();

      await expectLater(
        capability.getDailyPlan({
          'p_request': {'date': '2026-12-01', 'user_id': a},
        }),
        throwsA(
          isA<DailyPlanFailure>().having(
            (failure) => failure.code,
            'code',
            DailyPlanErrorCode.validationFailure,
          ),
        ),
      );
      expect(requests, isEmpty);
      capability.dispose();
    },
  );

  test('revocation before dispatch prevents an RPC', () async {
    await login();
    final capability = gateway();
    generation++;

    expect(capability.isCurrent, isFalse);
    await expectLater(
      capability.getDailyPlan({
        'p_request': {'date': '2026-12-01'},
      }),
      throwsA(
        isA<DailyPlanFailure>().having(
          (failure) => failure.code,
          'code',
          DailyPlanErrorCode.unauthorized,
        ),
      ),
    );
    expect(requests, isEmpty);
    capability.dispose();
  });

  test('same-user refresh rotation revokes the old capability', () async {
    await login();
    final capability = gateway();
    tokenGeneration++;

    await sdk.auth.refreshSession();

    expect(capability.isCurrent, isFalse);
    await expectLater(
      capability.getDailyPlan({
        'p_request': {'date': '2026-12-01'},
      }),
      throwsA(
        isA<DailyPlanFailure>().having(
          (failure) => failure.code,
          'code',
          DailyPlanErrorCode.unauthorized,
        ),
      ),
    );
    expect(requests, isEmpty);
    generation++;
    capability.dispose();
  });

  test('account replacement revokes the old capability', () async {
    await login();
    final capability = gateway();

    await sdk.auth.signOut(scope: SignOutScope.local);
    authUser = b;
    authSession = sidB;
    tokenGeneration = 0;
    generation++;
    await login();

    expect(capability.isCurrent, isFalse);
    await expectLater(
      capability.getDailyPlan({
        'p_request': {'date': '2026-12-01'},
      }),
      throwsA(
        isA<DailyPlanFailure>().having(
          (failure) => failure.code,
          'code',
          DailyPlanErrorCode.unauthorized,
        ),
      ),
    );
    expect(requests, isEmpty);
    capability.dispose();
  });

  test('late response after generation change is discarded', () async {
    await login();
    final started = Completer<void>();
    final pending = Completer<http.Response>();
    rpcResponse = (_) {
      if (!started.isCompleted) started.complete();
      return pending.future;
    };
    final capability = gateway();
    final request = capability.getDailyPlan({
      'p_request': {'date': '2026-12-01'},
    });
    await started.future;
    generation++;
    pending.complete(
      http.Response(
        jsonEncode({'plan_date': '2026-12-01'}),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );

    await expectLater(
      request,
      throwsA(
        isA<DailyPlanFailure>().having(
          (failure) => failure.code,
          'code',
          DailyPlanErrorCode.unauthorized,
        ),
      ),
    );
    capability.dispose();
  });

  test('server errors become fixed safe failures', () async {
    await login();
    rpcResponse = (_) async => http.Response(
      '{"message":"TEST_ONLY_PRIVATE_SERVER_DETAIL"}',
      503,
      headers: {'content-type': 'application/json'},
    );
    final capability = gateway();

    await expectLater(
      capability.getDailyPlan({
        'p_request': {'date': '2026-12-01'},
      }),
      throwsA(
        isA<DailyPlanFailure>()
            .having(
              (failure) => failure.code,
              'code',
              DailyPlanErrorCode.providerUnavailable,
            )
            .having((failure) => failure.retryable, 'retryable', isTrue)
            .having(
              (failure) => failure.toString(),
              'redacted',
              isNot(contains('TEST_ONLY_PRIVATE_SERVER_DETAIL')),
            ),
      ),
    );
    capability.dispose();
  });

  test(
    'request deadline maps to retryable network failure and cancels late response',
    () async {
      await login();
      final pending = Completer<http.Response>();
      rpcResponse = (_) => pending.future;
      final capability = gateway(timeout: const Duration(milliseconds: 50));

      await expectLater(
        capability.getDailyPlan({
          'p_request': {'date': '2026-12-01'},
        }),
        throwsA(
          isA<DailyPlanFailure>()
              .having(
                (failure) => failure.code,
                'code',
                DailyPlanErrorCode.networkUnavailable,
              )
              .having((failure) => failure.retryable, 'retryable', isTrue),
        ),
      );
      pending.complete(
        http.Response(
          jsonEncode({'ok': true}),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      await Future<void>.delayed(Duration.zero);
      capability.dispose();
    },
  );

  test(
    'redirects are rejected and borrowed clients remain caller-owned',
    () async {
      await login();
      rpcResponse = (_) async => http.Response(
        '',
        302,
        headers: {'location': 'https://example.invalid/collect'},
      );
      final capability = gateway();

      await expectLater(
        capability.getDailyPlan({
          'p_request': {'date': '2026-12-01'},
        }),
        throwsA(
          isA<DailyPlanFailure>().having(
            (failure) => failure.code,
            'code',
            DailyPlanErrorCode.internalError,
          ),
        ),
      );
      expect(requests.single.followRedirects, isFalse);
      capability.dispose();
      expect(sdk.auth.currentSession, isNotNull);

      tokenGeneration++;
      await sdk.auth.refreshSession();
      expect(sdk.auth.currentSession, isNotNull);
    },
  );

  test('service-role key is rejected before any request', () async {
    final serviceKey = _token(a, sidA, now, role: 'service_role');
    final serviceClient = SupabaseClient(
      origin,
      serviceKey,
      httpClient: network,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    expect(
      () => SupabaseDailyPlanSessionGateway(
        client: serviceClient,
        capturedGeneration: generation,
        currentGeneration: () => generation,
        httpClient: network,
        now: () => now,
      ),
      throwsA(
        isA<DailyPlanFailure>().having(
          (failure) => failure.code,
          'code',
          DailyPlanErrorCode.providerUnavailable,
        ),
      ),
    );
    expect(requests, isEmpty);
    await serviceClient.dispose();
  });
}
