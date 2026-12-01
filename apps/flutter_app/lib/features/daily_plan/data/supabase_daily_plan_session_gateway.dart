import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

import '../domain/completed_study_session.dart';
import '../domain/daily_plan.dart';
import 'daily_plan_repository.dart';

/// A fixed-operation PostgREST bridge for one caller-owned Supabase session.
///
/// The caller owns [client], its Auth lifecycle and [currentGeneration]. This
/// adapter captures only the verified session identity, expiry and access
/// token needed for one request lease. It never stores a refresh token, accepts
/// a learner-supplied URL/key, or disposes the caller's SDK client.
final class SupabaseDailyPlanSessionGateway
    implements DailyPlanStudySessionGateway {
  SupabaseDailyPlanSessionGateway({
    required SupabaseClient client,
    required int capturedGeneration,
    required int Function() currentGeneration,
    http.Client? httpClient,
    DateTime Function()? now,
    Duration requestTimeout = const Duration(seconds: 15),
  }) : _client = client,
       _capturedGeneration = capturedGeneration,
       _currentGeneration = currentGeneration,
       _httpClient = httpClient,
       _now = now ?? DateTime.now,
       _requestTimeout = requestTimeout {
    if (capturedGeneration < 0 ||
        requestTimeout <= Duration.zero ||
        requestTimeout > const Duration(seconds: 15)) {
      throw const DailyPlanFailure(DailyPlanErrorCode.validationFailure);
    }
    _origin = _trustedOrigin(client.rest.url);
    _publishableKey = _trustedPublicKey(client.auth.headers['apikey']);
    _captured = _DailyPlanSessionSnapshot.capture(
      client.auth.currentSession,
      _now(),
    );
  }

  final SupabaseClient _client;
  final int _capturedGeneration;
  final int Function() _currentGeneration;
  final http.Client? _httpClient;
  final DateTime Function() _now;
  final Duration _requestTimeout;
  late final Uri _origin;
  late final String _publishableKey;
  late final _DailyPlanSessionSnapshot _captured;
  bool _disposed = false;

  /// False after logout, token rotation, account replacement, generation
  /// change, expiry or explicit disposal. No credentials are exposed.
  @override
  bool get isCurrent {
    if (_disposed) return false;
    try {
      if (_currentGeneration() != _capturedGeneration) return false;
      final current = _DailyPlanSessionSnapshot.capture(
        _client.auth.currentSession,
        _now(),
      );
      return _captured.matches(current);
    } on Object {
      return false;
    }
  }

  @override
  Future<Object?> getDailyPlan(Map<String, Object> parameters) =>
      _invoke('get_daily_plan', parameters);

  @override
  Future<Object?> submitStudySession(Map<String, Object> parameters) =>
      _invoke('submit_study_session', parameters);

  /// Invalidates only this capability. The SupabaseClient and any borrowed
  /// HTTP client remain owned by the caller.
  void dispose() => _disposed = true;

  void _requireCurrent() {
    if (!isCurrent) {
      throw const DailyPlanFailure(DailyPlanErrorCode.unauthorized);
    }
  }

  Future<Object?> _invoke(
    String function,
    Map<String, Object> parameters,
  ) async {
    _requireCurrent();
    _validateParameters(function, parameters);

    final inner = _httpClient ?? http.Client();
    final transport = _CapturedDailyPlanHttp(
      inner: inner,
      ownsInner: _httpClient == null,
      origin: _origin,
      function: function,
      apiKey: _publishableKey,
      accessToken: _captured.accessToken,
      guard: _requireCurrent,
      timeout: _requestTimeout,
    );
    final rest = PostgrestClient(
      '${_origin.origin}/rest/v1',
      headers: {
        'apikey': _publishableKey,
        'Authorization': 'Bearer ${_captured.accessToken}',
      },
      httpClient: transport,
      retryEnabled: false,
      retryCount: 0,
      requestTimeout: _requestTimeout,
    );
    try {
      final result = await rest.rpc<Object?>(function, params: parameters);
      _requireCurrent();
      return result;
    } on DailyPlanFailure {
      _requireCurrent();
      rethrow;
    } on TimeoutException {
      _requireCurrent();
      throw const DailyPlanFailure(
        DailyPlanErrorCode.networkUnavailable,
        retryable: true,
      );
    } on http.ClientException {
      _requireCurrent();
      throw const DailyPlanFailure(
        DailyPlanErrorCode.networkUnavailable,
        retryable: true,
      );
    } on Object {
      _requireCurrent();
      throw const DailyPlanFailure(DailyPlanErrorCode.internalError);
    } finally {
      transport.close();
      await rest.dispose();
    }
  }

  static void _validateParameters(
    String function,
    Map<String, Object> parameters,
  ) {
    if (parameters.length != 1 || !parameters.containsKey('p_request')) {
      throw const DailyPlanFailure(DailyPlanErrorCode.validationFailure);
    }
    final raw = parameters['p_request'];
    if (raw is! Map<String, Object>) {
      throw const DailyPlanFailure(DailyPlanErrorCode.validationFailure);
    }
    try {
      if (function == 'get_daily_plan') {
        if (raw.length != 1 || raw['date'] is! String) {
          throw const FormatException();
        }
        DailyPlanDate(raw['date']! as String);
        return;
      }
      if (function != 'submit_study_session' ||
          raw.length != 5 ||
          !const {
            'client_event_id',
            'plan_date',
            'session_type',
            'started_at',
            'ended_at',
          }.every(raw.containsKey)) {
        throw const FormatException();
      }
      final eventId = raw['client_event_id'];
      final planDate = raw['plan_date'];
      final sessionType = raw['session_type'];
      final startedAt = raw['started_at'];
      final endedAt = raw['ended_at'];
      if (eventId is! String ||
          planDate is! String ||
          sessionType is! String ||
          startedAt is! String ||
          endedAt is! String) {
        throw const FormatException();
      }
      final areas = DailyPlanArea.values.where(
        (area) => area.wireName == sessionType,
      );
      if (areas.length != 1) throw const FormatException();
      final start = _canonicalUtc(startedAt);
      final end = _canonicalUtc(endedAt);
      CompletedStudySession(
        clientEventId: eventId,
        date: DailyPlanDate(planDate),
        area: areas.single,
        startedAt: start,
        endedAt: end,
      );
    } on Object {
      throw const DailyPlanFailure(DailyPlanErrorCode.validationFailure);
    }
  }

  static DateTime _canonicalUtc(String value) {
    final parsed = DateTime.parse(value);
    if (!parsed.isUtc || parsed.toIso8601String() != value) {
      throw const FormatException();
    }
    return parsed;
  }

  static Uri _trustedOrigin(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.path != '/rest/v1' ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const DailyPlanFailure(DailyPlanErrorCode.providerUnavailable);
    }
    return uri.replace(path: '', query: '', fragment: '');
  }

  static String _trustedPublicKey(Object? value) {
    if (value is! String ||
        value.isEmpty ||
        value.length > 32768 ||
        value.contains(RegExp(r'\s'))) {
      throw const DailyPlanFailure(DailyPlanErrorCode.providerUnavailable);
    }
    if (RegExp(r'^sb_publishable_[A-Za-z0-9_-]{10,200}$').hasMatch(value)) {
      return value;
    }
    try {
      if (_jwtPayload(value)['role'] == 'anon') return value;
    } on Object {
      // Fixed safe failure below.
    }
    throw const DailyPlanFailure(DailyPlanErrorCode.providerUnavailable);
  }

  static Map<String, Object?> _jwtPayload(String token) {
    if (token.length > 32768 || token.contains(RegExp(r'\s'))) {
      throw const FormatException();
    }
    final parts = token.split('.');
    if (parts.length != 3 || parts.any((part) => part.isEmpty)) {
      throw const FormatException();
    }
    final decoded = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (decoded is! Map<String, Object?>) throw const FormatException();
    return decoded;
  }
}

final class _DailyPlanSessionSnapshot {
  const _DailyPlanSessionSnapshot({
    required this.userId,
    required this.sessionId,
    required this.accessToken,
    required this.expiresAt,
  });

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  final String userId;
  final String sessionId;
  final String accessToken;
  final DateTime expiresAt;

  bool matches(_DailyPlanSessionSnapshot other) =>
      userId == other.userId &&
      sessionId == other.sessionId &&
      accessToken == other.accessToken &&
      expiresAt == other.expiresAt;

  static _DailyPlanSessionSnapshot capture(Session? session, DateTime now) {
    try {
      if (session == null || session.tokenType.toLowerCase() != 'bearer') {
        throw const FormatException();
      }
      final token = session.accessToken;
      final payload = SupabaseDailyPlanSessionGateway._jwtPayload(token);
      final userId = session.user.id.toLowerCase();
      final subject = payload['sub'];
      final sessionId = payload['session_id'];
      final expiry = payload['exp'];
      if (!_uuid.hasMatch(userId) ||
          subject is! String ||
          subject.toLowerCase() != userId ||
          sessionId is! String ||
          !_uuid.hasMatch(sessionId) ||
          payload['role'] != 'authenticated' ||
          expiry is! int ||
          expiry < 1 ||
          expiry > 253402300799) {
        throw const FormatException();
      }
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(
        expiry * 1000,
        isUtc: true,
      );
      if (!expiresAt.isAfter(now.toUtc())) throw const FormatException();
      return _DailyPlanSessionSnapshot(
        userId: userId,
        sessionId: sessionId,
        accessToken: token,
        expiresAt: expiresAt,
      );
    } on Object {
      throw const DailyPlanFailure(DailyPlanErrorCode.unauthorized);
    }
  }
}

final class _CapturedDailyPlanHttp extends http.BaseClient {
  _CapturedDailyPlanHttp({
    required http.Client inner,
    required this.ownsInner,
    required this.origin,
    required this.function,
    required this.apiKey,
    required this.accessToken,
    required this.guard,
    required this.timeout,
  }) : _inner = inner;

  static const _maximumRequestBytes = 16 * 1024;
  static const _maximumResponseBytes = 1024 * 1024;

  final http.Client _inner;
  final bool ownsInner;
  final Uri origin;
  final String function;
  final String apiKey;
  final String accessToken;
  final void Function() guard;
  final Duration timeout;

  Duration _remaining(Stopwatch elapsed) {
    final remaining = timeout - elapsed.elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    guard();
    final headers = {
      for (final entry in request.headers.entries)
        entry.key.toLowerCase(): entry.value,
    };
    if (request.method != 'POST' ||
        request.url.origin != origin.origin ||
        request.url.path != '/rest/v1/rpc/$function' ||
        request.url.hasQuery ||
        request.url.hasFragment ||
        (request.contentLength ?? 0) > _maximumRequestBytes ||
        headers['apikey'] != apiKey ||
        headers['authorization'] != 'Bearer $accessToken') {
      throw const DailyPlanFailure(DailyPlanErrorCode.unauthorized);
    }
    request.followRedirects = false;
    request.maxRedirects = 0;

    final elapsed = Stopwatch()..start();
    var timedOut = false;
    try {
      final pending = _inner.send(request);
      unawaited(
        pending.then<void>(
          (response) {
            if (timedOut) _discard(response.stream);
          },
          onError: (Object _, StackTrace __) {},
        ),
      );
      final response = await pending.timeout(
        timeout,
        onTimeout: () {
          timedOut = true;
          throw TimeoutException('Daily Plan request unavailable');
        },
      );
      guard();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _discard(response.stream);
        throw _statusFailure(response.statusCode);
      }
      if ((response.contentLength ?? 0) > _maximumResponseBytes) {
        _discard(response.stream);
        throw const DailyPlanFailure(DailyPlanErrorCode.internalError);
      }

      final bytes = BytesBuilder(copy: false);
      final iterator = StreamIterator<List<int>>(response.stream);
      try {
        while (await iterator.moveNext().timeout(_remaining(elapsed))) {
          final chunk = iterator.current;
          if (bytes.length + chunk.length > _maximumResponseBytes) {
            throw const DailyPlanFailure(DailyPlanErrorCode.internalError);
          }
          bytes.add(chunk);
        }
      } finally {
        final cancellation = Future<void>.sync(iterator.cancel);
        unawaited(
          cancellation.then<void>(
            (_) {},
            onError: (Object _, StackTrace __) {},
          ),
        );
      }
      guard();
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes.takeBytes()),
        response.statusCode,
        headers: response.headers,
        request: request,
        reasonPhrase: response.reasonPhrase,
        persistentConnection: response.persistentConnection,
      );
    } on DailyPlanFailure {
      rethrow;
    } on TimeoutException {
      throw const DailyPlanFailure(
        DailyPlanErrorCode.networkUnavailable,
        retryable: true,
      );
    } on http.ClientException {
      throw const DailyPlanFailure(
        DailyPlanErrorCode.networkUnavailable,
        retryable: true,
      );
    } on Object {
      throw const DailyPlanFailure(DailyPlanErrorCode.internalError);
    }
  }

  static DailyPlanFailure _statusFailure(int status) => switch (status) {
    400 => const DailyPlanFailure(DailyPlanErrorCode.validationFailure),
    401 => const DailyPlanFailure(DailyPlanErrorCode.unauthorized),
    403 => const DailyPlanFailure(DailyPlanErrorCode.forbidden),
    404 => const DailyPlanFailure(DailyPlanErrorCode.notFound),
    409 => const DailyPlanFailure(DailyPlanErrorCode.syncConflict),
    429 => const DailyPlanFailure(
      DailyPlanErrorCode.rateLimited,
      retryable: true,
    ),
    >= 500 => const DailyPlanFailure(
      DailyPlanErrorCode.providerUnavailable,
      retryable: true,
    ),
    _ => const DailyPlanFailure(DailyPlanErrorCode.internalError),
  };

  static void _discard(Stream<List<int>> stream) {
    final cancellation = Future<void>.sync(
      () => stream.listen((_) {}).cancel(),
    );
    unawaited(
      cancellation.then<void>(
        (_) {},
        onError: (Object _, StackTrace __) {},
      ),
    );
  }

  @override
  void close() {
    if (ownsInner) _inner.close();
  }
}
