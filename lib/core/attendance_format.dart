const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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

String formatClock(DateTime? value) {
  if (value == null) return '--';
  final local = value.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final suffix = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String formatWorkedMinutes(int? minutes) {
  if (minutes == null) return '--';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  if (hours == 0) return '$remainder min';
  return '$hours hr $remainder min';
}

String formatDayLabel(String? raw) {
  if (raw == null || raw.isEmpty) return 'Today';
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw);
  if (match == null) return raw;
  final date = DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  return '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]}';
}

String formatCoordinate(double? value) {
  if (value == null) return '--';
  return value.toStringAsFixed(5);
}

String punchStatusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'checked_in':
      return 'Punched in';
    case 'checked_out':
      return 'Punched out';
    case 'absent':
      return 'Absent';
    case 'present':
      return 'Present';
    case 'late':
      return 'Late';
    case 'half_day':
    case 'half_days':
      return 'Half day';
    case '':
      return 'Not marked';
    default:
      return status.replaceAll('_', ' ');
  }
}

String clientTimestamp([DateTime? clock]) {
  final local = (clock ?? DateTime.now()).toLocal();
  final offset = local.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final totalMinutes = offset.inMinutes.abs();
  final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
  final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)}'
      'T${two(local.hour)}:${two(local.minute)}:${two(local.second)}'
      '$sign$hours:$minutes';
}
