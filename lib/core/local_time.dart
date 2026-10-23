import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

DateTime? nowInTimeZone(String? iana) {
  if (iana == null || iana.isEmpty) return null;
  try {
    return tz.TZDateTime.now(tz.getLocation(iana));
  } catch (_) {
    return null;
  }
}

bool isNightHour(DateTime time) => time.hour < 6 || time.hour >= 18;

String relativeTime(DateTime time, {DateTime? now}) {
  final delta = (now ?? DateTime.now()).difference(time);
  if (delta.inSeconds < 45) return 'just now';
  if (delta.inMinutes < 60) return '${delta.inMinutes}m ago';
  if (delta.inHours < 24) return '${delta.inHours}h ago';
  if (delta.inDays < 7) return '${delta.inDays}d ago';
  return DateFormat('MMM d').format(time);
}

String lastOnlinePhrase(DateTime time, {DateTime? now}) {
  final delta = (now ?? DateTime.now()).difference(time);
  if (delta.isNegative || delta.inSeconds < 45) return 'Last online just now';
  if (delta.inMinutes < 60) {
    final n = delta.inMinutes;
    return 'Last online $n min. ago';
  }
  if (delta.inHours < 24) {
    final n = delta.inHours;
    return 'Last online $n hr. ago';
  }
  if (delta.inDays == 1) return 'Last online yesterday';
  if (delta.inDays < 7) return 'Last online ${delta.inDays} days ago';
  return 'Last online ${DateFormat('MMM d').format(time)}';
}

({String abbreviation, String clock, String? offset})? localTimeCard(
  String? iana, {
  DateTime? now,
  bool clock24 = false,
}) {
  final theirs = nowInTimeZone(iana);
  if (theirs == null) return null;
  final mine = now ?? DateTime.now();
  final minutes =
      theirs.timeZoneOffset.inMinutes - mine.timeZoneOffset.inMinutes;
  String? offset;
  if (minutes.abs() >= 30) {
    final hours = (minutes / 60).round().abs();
    offset = minutes > 0 ? '$hours hr ahead' : '$hours hr behind';
  }
  return (
    abbreviation: theirs.timeZoneName,
    clock: clockTime(theirs, clock24: clock24),
    offset: offset,
  );
}

/// Clock time honoring the user's Mattermost `use_military_time` preference.
String clockTime(DateTime time, {required bool clock24}) {
  return DateFormat(clock24 ? 'HH:mm' : 'h:mm a').format(time);
}

/// Full timestamp for hover tooltips, e.g. "Wednesday, October 22, 2026 at 9:22 PM".
String fullTimestamp(DateTime time, {required bool clock24}) {
  return '${DateFormat('EEEE, MMMM d, y').format(time)} at ${clockTime(time, clock24: clock24)}';
}

/// Day separator label like Mattermost's: "Today", "Yesterday",
/// "September 30", or "December 31, 2025" for other years.
String dayLabel(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final day = DateTime(date.year, date.month, date.day);
  final diff = DateTime(today.year, today.month, today.day).difference(day);
  if (diff.inDays == 0) return 'Today';
  if (diff.inDays == 1) return 'Yesterday';
  if (date.year == today.year) return DateFormat('MMMM d').format(date);
  return DateFormat('MMMM d, y').format(date);
}

/// Compact stamp for lists that mix days: the clock for today, else the date.
String shortStamp(DateTime time, {required bool clock24, DateTime? now}) {
  final today = now ?? DateTime.now();
  if (time.year == today.year &&
      time.month == today.month &&
      time.day == today.day) {
    return clockTime(time, clock24: clock24);
  }
  if (time.year == today.year) return DateFormat('MMM d').format(time);
  return DateFormat('MMM d, y').format(time);
}
