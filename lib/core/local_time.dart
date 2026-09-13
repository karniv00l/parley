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
  return DateFormat('d MMM').format(time);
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
    clock: DateFormat('h:mm a').format(theirs),
    offset: offset,
  );
}
