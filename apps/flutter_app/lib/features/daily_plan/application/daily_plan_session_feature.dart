import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

import '../data/daily_plan_repository.dart';
import '../data/supabase_daily_plan_session_gateway.dart';
import '../domain/daily_plan.dart';
import '../domain/profile_local_plan_date.dart';
import 'daily_plan_provider.dart';

/// A builder accepted by the caller-owned Auth runtime's ready-session gate.
typedef DailyPlanReadySessionAdapterBuilder<T> =
    T Function(
      SupabaseClient client,
      int capturedGeneration,
      int Function() currentGeneration,
    );

/// The generic factory exposed by PersistentAccountStartup.
///
/// Production callers pass startup.createReadySessionAdapter (or a typed
/// forwarding closure), never a raw SDK client or a mutable global provider.
typedef DailyPlanReadySessionAdapterFactory =
    T Function<T>(DailyPlanReadySessionAdapterBuilder<T> builder);

/// One explicitly installed Daily Plan capability for one ready account.
///
/// The caller must create this through PersistentAccountStartup's
/// createReadySessionAdapter after startup has persisted the rotated refresh
/// secret and completed own-profile readiness. The owner factory rejects early
/// creation and binds the gateway to the captured session generation.
final class DailyPlanSessionFeature {
  DailyPlanSessionFeature._({
    required this.repository,
    required this.profileDate,
    required SupabaseDailyPlanSessionGateway gateway,
  }) : _gateway = gateway;

  /// Compose with a date already resolved from the verified own profile.
  ///
  /// The owner factory still rejects construction before vault/profile
  /// readiness; the default preview providers remain null.
  static DailyPlanSessionFeature fromReadySession({
    required DailyPlanReadySessionAdapterFactory createReadySessionAdapter,
    required DailyPlanDate profileDate,
    http.Client? httpClient,
    DateTime Function()? now,
    Duration requestTimeout = const Duration(seconds: 15),
  }) => _create(
    createReadySessionAdapter: createReadySessionAdapter,
    resolveProfileDate: () => profileDate,
    httpClient: httpClient,
    now: now,
    requestTimeout: requestTimeout,
  );

  /// Resolve the date from the ready profile's IANA timezone and current instant.
  ///
  /// [profileTimezone] is evaluated only inside the owner factory's builder,
  /// after its vault and own-profile readiness checks. It must return the
  /// verified profile timezone, never a learner-editable timezone.
  static DailyPlanSessionFeature fromReadyProfile({
    required DailyPlanReadySessionAdapterFactory createReadySessionAdapter,
    required String Function() profileTimezone,
    http.Client? httpClient,
    DateTime Function()? now,
    Duration requestTimeout = const Duration(seconds: 15),
  }) {
    final clock = now ?? DateTime.now;
    return _create(
      createReadySessionAdapter: createReadySessionAdapter,
      resolveProfileDate: () => ProfileLocalPlanDate.resolve(
        profileTimezone: profileTimezone(),
        instant: clock(),
      ),
      httpClient: httpClient,
      now: clock,
      requestTimeout: requestTimeout,
    );
  }

  static DailyPlanSessionFeature _create({
    required DailyPlanReadySessionAdapterFactory createReadySessionAdapter,
    required DailyPlanDate Function() resolveProfileDate,
    http.Client? httpClient,
    DateTime Function()? now,
    required Duration requestTimeout,
  }) {
    late final DailyPlanDate profileDate;
    final clock = now ?? DateTime.now;
    final gateway = createReadySessionAdapter<SupabaseDailyPlanSessionGateway>(
      (client, capturedGeneration, currentGeneration) {
        profileDate = resolveProfileDate();
        return SupabaseDailyPlanSessionGateway(
          client: client,
          capturedGeneration: capturedGeneration,
          currentGeneration: currentGeneration,
          httpClient: httpClient,
          now: clock,
          requestTimeout: requestTimeout,
        );
      },
    );
    return DailyPlanSessionFeature._(
      repository: DailyPlanRepository(gateway),
      profileDate: profileDate,
      gateway: gateway,
    );
  }

  final DailyPlanRepository repository;
  final DailyPlanDate profileDate;
  final SupabaseDailyPlanSessionGateway _gateway;

  bool get isCurrent => repository.isCurrent;

  /// Install only inside the subtree owned by the authenticated host.
  ///
  /// Both global providers remain null in the ordinary preview application.
  Widget wrap(Widget child) => ProviderScope(
    overrides: [
      dailyPlanRepositoryProvider.overrideWithValue(repository),
      profileDailyPlanDateProvider.overrideWithValue(profileDate),
    ],
    child: child,
  );

  /// Revoke this feature capability without closing the borrowed SDK client
  /// or HTTP client. The caller remains responsible for owner shutdown.
  void dispose() => _gateway.dispose();
}
