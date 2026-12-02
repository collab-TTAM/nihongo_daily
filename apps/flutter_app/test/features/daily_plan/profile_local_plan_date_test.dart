import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/daily_plan/domain/profile_local_plan_date.dart';

void main() {
  test(
    'profile date follows Vietnam timezone across exact local midnight',
    () {
      expect(
        ProfileLocalPlanDate.resolve(
          profileTimezone: 'Asia/Ho_Chi_Minh',
          instant: DateTime.utc(2026, 12, 1, 16, 59),
        ).value,
        '2026-12-01',
      );
      expect(
        ProfileLocalPlanDate.resolve(
          profileTimezone: 'Asia/Ho_Chi_Minh',
          instant: DateTime.utc(2026, 12, 1, 17),
        ).value,
        '2026-12-02',
      );
    },
  );

  test('the same instant follows the profile zone, not the device zone', () {
    final instant = DateTime.utc(2026, 12, 1, 15);
    expect(
      ProfileLocalPlanDate.resolve(
        profileTimezone: 'Asia/Ho_Chi_Minh',
        instant: instant,
      ).value,
      '2026-12-01',
    );
    expect(
      ProfileLocalPlanDate.resolve(
        profileTimezone: 'Asia/Tokyo',
        instant: instant,
      ).value,
      '2026-12-02',
    );
  });

  test('IANA DST gap and fold do not shift the profile calendar day', () {
    final springMidnight = [
      DateTime.utc(2026, 3, 8, 4, 59),
      DateTime.utc(2026, 3, 8, 5),
    ];
    expect(
      ProfileLocalPlanDate.resolve(
        profileTimezone: 'America/New_York',
        instant: springMidnight.first,
      ).value,
      '2026-03-07',
    );
    expect(
      ProfileLocalPlanDate.resolve(
        profileTimezone: 'America/New_York',
        instant: springMidnight.last,
      ).value,
      '2026-03-08',
    );

    for (final instant in [
      DateTime.utc(2026, 3, 8, 6, 59),
      DateTime.utc(2026, 3, 8, 7),
      DateTime.utc(2026, 11, 1, 5, 59),
      DateTime.utc(2026, 11, 1, 6),
    ]) {
      expect(
        ProfileLocalPlanDate.resolve(
          profileTimezone: 'America/New_York',
          instant: instant,
        ).value,
        instant.month == 3 ? '2026-03-08' : '2026-11-01',
      );
    }
  });

  test('legacy Asia/Saigon alias resolves to the canonical Vietnam zone', () {
    expect(
      ProfileLocalPlanDate.resolve(
        profileTimezone: 'Asia/Saigon',
        instant: DateTime.utc(2026, 12, 1, 17),
      ).value,
      '2026-12-02',
    );
  });

  test('invalid profile timezones fail closed without a device fallback', () {
    for (final zone in [
      '',
      'America/Unknown',
      'UTC+07:00',
      'Asia/Ho Chi Minh',
    ]) {
      expect(
        () => ProfileLocalPlanDate.resolve(
          profileTimezone: zone,
          instant: DateTime.utc(2026, 12, 1, 17),
        ),
        throwsFormatException,
        reason: zone,
      );
    }
  });
}
