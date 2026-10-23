import 'package:flutter_test/flutter_test.dart';
import 'package:parley/core/local_time.dart';
import 'package:parley/models/models.dart';

void main() {
  final now = DateTime(2026, 9, 13, 9, 21);

  test('lastOnlinePhrase uses Mattermost-style units', () {
    expect(
      lastOnlinePhrase(now.subtract(const Duration(seconds: 10)), now: now),
      'Last online just now',
    );
    expect(
      lastOnlinePhrase(now.subtract(const Duration(minutes: 1)), now: now),
      'Last online 1 min. ago',
    );
    expect(
      lastOnlinePhrase(now.subtract(const Duration(hours: 1)), now: now),
      'Last online 1 hr. ago',
    );
    expect(
      lastOnlinePhrase(now.subtract(const Duration(days: 1)), now: now),
      'Last online yesterday',
    );
  });

  test('system admin role becomes a profile badge', () {
    const user = MmUser(
      id: 'u',
      username: 'konon',
      email: 'k@example.com',
      roles: 'system_user system_admin',
    );
    expect(user.roleBadge, 'SYSTEM ADMIN');
    expect(const MmUser(id: 'u', username: 'a', email: '').roleBadge, isNull);
  });

  test('dayLabel reads like Mattermost separators', () {
    final now = DateTime(2026, 10, 23, 18);
    expect(dayLabel(DateTime(2026, 10, 23, 8), now: now), 'Today');
    expect(dayLabel(DateTime(2026, 10, 22, 23), now: now), 'Yesterday');
    expect(dayLabel(DateTime(2026, 9, 30), now: now), 'September 30');
    expect(dayLabel(DateTime(2025, 12, 31), now: now), 'December 31, 2025');
  });

  test('clockTime honours the 24-hour preference', () {
    final time = DateTime(2026, 10, 22, 21, 22);
    expect(clockTime(time, clock24: false), '9:22 PM');
    expect(clockTime(time, clock24: true), '21:22');
  });
}
