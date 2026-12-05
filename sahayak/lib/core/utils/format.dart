const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Today, 4:30 PM", "Tomorrow, 10:00 AM", "18 Nov, 2:00 PM".
String formatWhen(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  if (_sameDay(t, n)) return 'Today, ${formatTime(t)}';
  if (_sameDay(t, n.add(const Duration(days: 1)))) {
    return 'Tomorrow, ${formatTime(t)}';
  }
  if (_sameDay(t, n.subtract(const Duration(days: 1)))) {
    return 'Yesterday, ${formatTime(t)}';
  }
  return '${t.day} ${_months[t.month - 1]}, ${formatTime(t)}';
}

String formatDate(DateTime t) => '${t.day} ${_months[t.month - 1]} ${t.year}';

/// 00:12:05 style elapsed time.
String formatElapsed(Duration d) {
  final total = d.isNegative ? Duration.zero : d;
  final h = total.inHours.toString().padLeft(2, '0');
  final m = (total.inMinutes % 60).toString().padLeft(2, '0');
  final s = (total.inSeconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

/// Masks a phone number for privacy: +91 98••• ••223.
String maskPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return phone;
  final last10 = digits.substring(digits.length - 10);
  return '+91 ${last10.substring(0, 2)}••• ••${last10.substring(7)}';
}
