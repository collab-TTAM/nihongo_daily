import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/daily_plan_repository.dart';
import '../domain/daily_plan.dart';

/// Installed only by a caller that owns a verified Supabase session gateway.
/// The normal preview deliberately has no Auth or save-success simulation.
final dailyPlanRepositoryProvider = Provider<DailyPlanRepository?>(
  (ref) => null,
);

/// A profile-local calendar date supplied by the authenticated profile layer.
/// A missing value never falls back to the device clock or timezone.
final profileDailyPlanDateProvider = Provider<DailyPlanDate?>((ref) => null);

final dailyPlanProvider = FutureProvider.autoDispose<DailyPlan>((ref) {
  final repository = ref.watch(dailyPlanRepositoryProvider);
  final date = ref.watch(profileDailyPlanDateProvider);
  if (repository == null || date == null) {
    throw const DailyPlanFailure(DailyPlanErrorCode.providerUnavailable);
  }
  return repository.load(date);
});
