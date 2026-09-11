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
