import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import 'daily_plan.dart';

/// Converts an absolute instant to the calendar day in a trusted profile zone.
///
/// This resolver never reads or changes the device's local timezone. The
/// timezone callback is supplied by the ready-profile owner, not learner input.
final class ProfileLocalPlanDate {
  ProfileLocalPlanDate._();

  static bool _databaseInitialized = false;
  static final _zoneName = RegExp(
    r'^[A-Za-z0-9_+-]+(?:/[A-Za-z0-9_+-]+)*$',
  );

  static DailyPlanDate resolve({
    required String profileTimezone,
    required DateTime instant,
  }) {
    if (profileTimezone.isEmpty ||
        profileTimezone.length > 100 ||
        !_zoneName.hasMatch(profileTimezone)) {
      throw const FormatException('Invalid profile timezone');
    }

    final canonicalZone = switch (profileTimezone) {
      'Asia/Saigon' => 'Asia/Ho_Chi_Minh',
      'UTC' => 'Etc/UTC',
      'GMT' => 'Etc/GMT',
      _ => profileTimezone,
    };

    try {
      if (!_databaseInitialized) {
        timezone_data.initializeTimeZones();
        _databaseInitialized = true;
      }
      final local = timezone.TZDateTime.from(
        instant.toUtc(),
        timezone.getLocation(canonicalZone),
      );
      return DailyPlanDate(
        '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}',
      );
    } on FormatException {
      rethrow;
    } on Object {
      throw const FormatException('Invalid profile timezone');
    }
  }
}
