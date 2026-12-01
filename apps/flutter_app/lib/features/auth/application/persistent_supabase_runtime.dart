import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:supabase/supabase.dart';
import '../../srs/application/srs_study_runtime.dart';
import '../../srs/data/durable_review_repository.dart';
import '../../srs/data/review_repository.dart';
import '../../srs/data/supabase_review_binding.dart';
import '../data/persistent_account_access.dart';
import '../data/session_credential_vault.dart';
import '../data/supabase_account_access.dart';
import 'account_controller.dart';
import 'account_provider.dart';
import 'session_refresh_scheduler.dart';
import 'account_session_notice.dart';
import 'account_session_refresh.dart';

/// Builds a feature adapter from a ready, persisted Supabase session.
/// The SDK client is borrowed: adapters must not mutate Auth or dispose it.
typedef ReadySessionAdapterBuilder<T> =
    T Function(
      SupabaseClient client,
      int capturedGeneration,
      int Function() currentGeneration,
    );

/// Exclusively owns an SDK client with auto-refresh disabled and no Session JSON
/// persistence. Caller installs [account] only after [start] settles. The default
/// application never invokes this assembly or supplies project configuration.
final class PersistentSupabaseRuntime
    implements AccountSessionNoticeSource, AccountSessionRefreshAction {
  PersistentSupabaseRuntime({
    required String projectUrl,
    required String publishableKey,
    required SessionCredentialVault vault,
    required DurableReviewStore store,
    http.Client? httpClient,
    DateTime Function()? now,
    bool automaticRefresh = false,
    Duration requestTimeout = const Duration(seconds: 15),
  }) {
    if (kIsWeb) {
      // The pinned SDK broadcasts Auth session objects between browser tabs.
      // No browser token persistence/restore is authorized by this assembly.
      throw const SessionVaultFailure(SessionVaultError.unavailable);
    }
    final url = SupabaseReviewBinding.validateProjectUrl(projectUrl);
    final key = SupabaseReviewBinding.validatePublicKey(publishableKey);
    if (vault.target !=
        '${SessionCredentialVault.targetPrefix}${Uri.parse(url).origin.toLowerCase()}') {
      throw const SessionVaultFailure(SessionVaultError.invalidInput);
    }
    if (requestTimeout <= Duration.zero ||
        requestTimeout > const Duration(seconds: 15)) {
      throw const SessionVaultFailure(SessionVaultError.invalidInput);
    }
    if (PersistentAccountAccess.isTargetOwned(vault.target)) {
      throw const SessionVaultFailure(SessionVaultError.unavailable);
    }
    _network = _BoundedSessionHttp(
      httpClient ?? http.Client(),
      httpClient == null,
      Uri.parse(url),
      requestTimeout,
    );
    hierarchicalLoggingEnabled = true;
    Logger('supabase').level = Level.OFF;
    Logger('supabase.auth').level = Level.OFF;
    Logger('supabase.postgrest').level = Level.OFF;
    _client = SupabaseClient(
      url,
      key,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: _network,
    );
    _binding = SupabaseReviewBinding(
      client: _client,
      projectUrl: url,
      publishableKey: key,
      httpClient: _network,
      now: now,
    );
    _port = _OwnedSdkAccess(_client, _binding, _network);
    persistence = PersistentAccountAccess(sdk: _port, vault: vault);
    account = createSupabaseAccountRuntime(
      _binding,
      store: store,
      access: persistence,
    );
    _noticeSubscription = persistence.sessionChanges.listen(
      (_) => _publishNotice(),
      onError: (Object _, StackTrace __) =>
          _setNotice(AccountSessionNotice.needsLogin),
    );
    if (automaticRefresh) {
      _refreshScheduler = SessionRefreshScheduler(
        current: () {
          final generation = persistence.sessionGeneration;
          final session = persistence.currentSession;
          final expiry = _binding.currentExpiresAt;
          if (session == null ||
              expiry == null ||
              generation != persistence.sessionGeneration) {
            return null;
          }
          return RefreshLease(session, expiry, generation: generation);
        },
        refresh: _refreshThroughOwner,
        now: now,
      );
      _refreshSubscription = persistence.sessionChanges.listen(
        (_) => _refreshScheduler?.update(),
        onError: (Object _, StackTrace __) => _refreshScheduler?.dispose(),
        onDone: () => _refreshScheduler?.dispose(),
      );
    }
  }
  late final SupabaseClient _client;
  late final _BoundedSessionHttp _network;
  late final SupabaseReviewBinding _binding;
  late final _OwnedSdkAccess _port;
  late final PersistentAccountAccess persistence;
  late final AccountController<SrsStudyRuntime> account;
  Future<void>? _closing;
  final _noticeEvents = StreamController<AccountSessionNotice>.broadcast();
  StreamSubscription<void>? _noticeSubscription;
  AccountSessionNotice _notice = AccountSessionNotice.none;
  @override
  AccountSessionNotice get notice => _notice;
  @override
  late final Stream<AccountSessionNotice> noticeChanges = _noticeEvents.stream;
  void _setNotice(AccountSessionNotice value) {
    if (_closing != null || _noticeEvents.isClosed || value == _notice) return;
    _notice = value;
    _noticeEvents.add(value);
  }

  void _publishNotice() => _setNotice(switch (persistence.phase) {
    SessionPersistencePhase.restoring ||
    SessionPersistencePhase.saving => AccountSessionNotice.checking,
    SessionPersistencePhase.failed => AccountSessionNotice.needsLogin,
    _ => AccountSessionNotice.none,
  });
  SessionRefreshScheduler? _refreshScheduler;
  Future<void>? _refreshOperation;
  StreamSubscription<void>? _refreshSubscription;
  SessionRefreshPhase? get refreshPhase => _refreshScheduler?.phase;
  void resume() => _refreshScheduler?.update();

  Future<void> start() async {
    try {
      await persistence.start();
    } finally {
      _publishNotice();
    }
    _refreshScheduler?.update();
  }

  @override
  Future<void> refresh() => _refreshThroughOwner();

  /// Scheduled and explicit refresh share one persistence operation. Without
  /// this owner-level coalescing, a manual UI action racing the scheduler is
  /// rejected by PersistentAccountAccess while its operation slot is occupied.
  Future<void> _refreshThroughOwner() {
    final inFlight = _refreshOperation;
    if (inFlight != null) return inFlight;
    late final Future<void> operation;
    operation = persistence.refresh().whenComplete(() {
      if (identical(_refreshOperation, operation)) _refreshOperation = null;
    });
    _refreshOperation = operation;
    return operation;
  }

  /// Builds a trusted feature adapter only from the exact session whose
  /// rotated refresh secret is persisted and whose own profile is ready.
  ///
  /// The builder receives the caller-owned SDK client as a borrowed dependency.
  /// It must not mutate Auth, close the client, select another project, or retain
  /// an unguarded session. Every asynchronous adapter operation must compare its
  /// captured generation with [currentGeneration]; a revoked lease returns -1.
  T createReadySessionAdapter<T>(ReadySessionAdapterBuilder<T> builder) {
    final session = account.readySession;
    final generation = persistence.sessionGeneration;
    if (_closing != null ||
        !persistence.hasVaultOwner ||
        persistence.phase != SessionPersistencePhase.ready ||
        session == null ||
        !identical(session, persistence.currentSession)) {
      throw const ReviewTransportFailure(ReviewErrorCode.unauthorized);
    }

    int currentGeneration() {
      if (_closing != null ||
          persistence.phase != SessionPersistencePhase.ready ||
          persistence.sessionGeneration != generation ||
          !identical(account.readySession, session) ||
          !identical(persistence.currentSession, session)) {
        return -1;
      }
      return generation;
    }

    if (currentGeneration() != generation) {
      throw const ReviewTransportFailure(ReviewErrorCode.unauthorized);
    }
    final adapter = builder(_client, generation, currentGeneration);
    if (currentGeneration() != generation) {
      throw const ReviewTransportFailure(ReviewErrorCode.unauthorized);
    }
    return adapter;
  }

  /// Shutdown preserves confirmed credentials; failed interrupted cleanup is
  /// retryable and never releases the vault owner before its clear succeeds.
  Future<void> close() {
    if (_closing != null) return _closing!;
    late final Future<void> result;
    result = () async {
      try {
        account.dispose();
        _refreshScheduler?.dispose();
        await _noticeSubscription?.cancel();
        _notice = AccountSessionNotice.none;
        unawaited(_noticeEvents.close());
        await _refreshSubscription?.cancel();
        await persistence.close();
        await _port.close();
        _binding.dispose();
        await _client.dispose();
        _network.close();
      } on Object {
        if (identical(_closing, result)) _closing = null;
        throw const SessionVaultFailure(SessionVaultError.unavailable);
      }
    }();
    _closing = result;
    return result;
  }
}

/// Builds the production bounded transport for a focused transport test.
/// This is not an application configuration or learner-facing entry point.
@visibleForTesting
http.Client createBoundedSessionHttpForTesting({
  required http.Client inner,
  required Uri origin,
  required Duration timeout,
}) => _BoundedSessionHttp(inner, false, origin, timeout);

/// One bounded attempt; timed-out responses cannot reach the SDK later.
final class _BoundedSessionHttp extends http.BaseClient {
  _BoundedSessionHttp(this.inner, this.owns, this.origin, this.timeout);
  final http.Client inner;
  final bool owns;
  final Uri origin;
  final Duration timeout;
  ReviewTransportFailure? _authTransportFailure;

  void beginAuthOperation() => _authTransportFailure = null;

  ReviewTransportFailure? takeAuthTransportFailure() {
    final failure = _authTransportFailure;
    _authTransportFailure = null;
    return failure;
  }

  Duration _remaining(Stopwatch elapsed) {
    final remaining = timeout - elapsed.elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final authRequest = request.url.path.startsWith('/auth/v1/');
    if (request.url.origin != origin.origin ||
        (!authRequest && !request.url.path.startsWith('/rest/v1/'))) {
      throw const ReviewTransportFailure(ReviewErrorCode.unauthorized);
    }
    if (authRequest) _authTransportFailure = null;
    request.followRedirects = false;
    final elapsed = Stopwatch()..start();
    var timedOut = false;
    try {
      final pending = inner.send(request);
      unawaited(
        pending.then<void>((response) async {
          if (timedOut) await response.stream.listen((_) {}).cancel();
        }, onError: (Object _, StackTrace __) {}),
      );
      final response = await pending.timeout(
        timeout,
        onTimeout: () {
          timedOut = true;
          throw TimeoutException('Session request unavailable');
        },
      );
      const maximum = 1024 * 1024;
      if ((response.contentLength ?? 0) > maximum) {
        // An oversized response is unusable. Start cancellation without
        // waiting for an untrusted stream's onCancel acknowledgement.
        final cancellation = Future<void>.sync(
          () => response.stream.listen((_) {}).cancel(),
        );
        unawaited(
          cancellation.then<void>(
            (_) {},
            onError: (Object _, StackTrace __) {},
          ),
        );
        throw const ReviewTransportFailure(ReviewErrorCode.internalError);
      }
      final bytes = BytesBuilder(copy: false);
      final iterator = StreamIterator(response.stream);
      try {
        while (await iterator.moveNext().timeout(_remaining(elapsed))) {
          final chunk = iterator.current;
          if (bytes.length + chunk.length > maximum) {
            throw const ReviewTransportFailure(ReviewErrorCode.internalError);
          }
          bytes.add(chunk);
        }
      } finally {
        // Start cancellation immediately, but never await its acknowledgement:
        // an untrusted stream's onCancel callback may remain pending forever.
        // Only a fully buffered response can reach the SDK, so detaching this
        // cleanup cannot expose a partial or late Auth response.
        final cancellation = Future<void>.sync(iterator.cancel);
        unawaited(
          cancellation.then<void>(
            (_) {},
            onError: (Object _, StackTrace __) {},
          ),
        );
      }
      return http.StreamedResponse(
        Stream.value(bytes.takeBytes()),
        response.statusCode,
        headers: response.headers,
        request: request,
      );
    } on ReviewTransportFailure catch (failure) {
      if (authRequest) _authTransportFailure = failure;
      rethrow;
    } on TimeoutException {
      const failure = ReviewTransportFailure(
        ReviewErrorCode.networkUnavailable,
        retryable: true,
      );
      if (authRequest) _authTransportFailure = failure;
      throw failure;
    } on http.ClientException {
      const failure = ReviewTransportFailure(
        ReviewErrorCode.networkUnavailable,
        retryable: true,
      );
      if (authRequest) _authTransportFailure = failure;
      throw failure;
    } on Object {
      const failure = ReviewTransportFailure(ReviewErrorCode.internalError);
      if (authRequest) _authTransportFailure = failure;
      throw failure;
    }
  }

  @override
  void close() {
    if (owns) inner.close();
  }
}

final class _OwnedSdkAccess implements RefreshableAccountAccess {
  _OwnedSdkAccess(this.client, this.binding, this.network) {
    _bindingSubscription = binding.sessionChanges.listen((_) {
      if (binding.shouldForwardSessionChangeToPersistence) {
        _events.add(null);
      }
    }, onError: (Object _, StackTrace __) => _events.addError(_failure()));
    // Binding retains ReviewSession identity on same-lifecycle refresh and does
    // not emit a review invalidation. Persistence also needs every SDK rotation.
    _authSubscription = client.auth.onAuthStateChange.listen((state) {
      if (binding.acceptsCurrentAuthState(state)) _events.add(null);
    }, onError: (Object _, StackTrace __) => _events.addError(_failure()));
  }
  final SupabaseClient client;
  final SupabaseReviewBinding binding;
  final _BoundedSessionHttp network;
  // Deliver lifecycle snapshots synchronously. An async queue can replay a
  // transient null from User A after User B's Auth operation has settled and
  // incorrectly clear B's just-persisted refresh token. During owned Auth
  // operations, PersistentAccountAccess ignores callbacks while _authInFlight;
  // _settle then samples the final SDK state and drains its writes.
  final _events = StreamController<void>.broadcast(sync: true);
  late final StreamSubscription<void> _bindingSubscription;
  late final StreamSubscription<AuthState> _authSubscription;
  static ReviewTransportFailure _failure() =>
      const ReviewTransportFailure(ReviewErrorCode.unauthorized);

  Future<void> _authOperation(Future<void> Function() action) async {
    network.beginAuthOperation();
    try {
      await action();
      final failure = network.takeAuthTransportFailure();
      if (failure != null) throw failure;
      // Do not make persistence readiness depend on delivery timing of the
      // SDK's asynchronous broadcast stream. Reconcile the final owned SDK
      // session now; queued duplicate events remain lifecycle-guarded.
      binding.synchronizeOwnedAuthSession();
    } on ReviewTransportFailure {
      network.takeAuthTransportFailure();
      rethrow;
    } on Object {
      // Supabase Auth may wrap errors thrown by its injected HTTP client in an
      // AuthException. Preserve only our typed, redacted transport category.
      throw network.takeAuthTransportFailure() ?? _failure();
    }
  }

  @override
  Stream<void> get sessionChanges => _events.stream;
  @override
  ReviewSession? get currentSession => binding.currentSession;
  @override
  String? get currentRefreshToken =>
      currentSession == null ? null : client.auth.currentSession?.refreshToken;
  @override
  Future<void> signIn(String email, String password) => _authOperation(
    () => SupabaseAccountAccess(binding).signIn(email, password),
  );
  @override
  Future<void> signOut() => binding.signOutLocally();
  @override
  Future<void> restore(String refreshToken) => _authOperation(() {
    binding.beginOwnedAuthOperation();
    return client.auth.setSession(refreshToken);
  });

  @override
  Future<void> refresh() => _authOperation(() {
    binding.beginOwnedAuthOperation();
    return client.auth.refreshSession();
  });

  Future<void> close() async {
    await _bindingSubscription.cancel();
    await _authSubscription.cancel();
    await _events.close();
  }
}
