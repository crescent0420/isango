/// Times are stored in UTC and shown in Kigali time (requirement rule 4).
/// Rwanda is UTC+2 all year (no daylight saving), so a fixed offset is exact.
const kigaliOffset = Duration(hours: 2);

/// The Kigali wall-clock time for a UTC moment. Read its year, month, day,
/// hour and minute; don't compare it with real UTC times.
DateTime toKigali(DateTime moment) => moment.toUtc().add(kigaliOffset);

/// The UTC moment for a date and time picked on a Kigali clock.
DateTime fromKigali(
  int year,
  int month,
  int day, [
  int hour = 0,
  int minute = 0,
]) => DateTime.utc(year, month, day, hour, minute).subtract(kigaliOffset);

/// The UTC moment when the Kigali day containing [now] ends.
DateTime endOfKigaliDay(DateTime now) {
  final k = toKigali(now);
  return fromKigali(k.year, k.month, k.day + 1);
}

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

String _two(int n) => n.toString().padLeft(2, '0');

/// e.g. "Wed 20 Jan 2027".
String formatDate(DateTime moment) {
  final k = toKigali(moment);
  return '${_weekdays[k.weekday - 1]} ${k.day} ${_months[k.month - 1]} ${k.year}';
}

/// e.g. "14:00" (24-hour clock, as used in Rwanda).
String formatTime(DateTime moment) {
  final k = toKigali(moment);
  return '${_two(k.hour)}:${_two(k.minute)}';
}

/// e.g. "Wed 20 Jan 2027, 14:00 - 16:00", or both dates when it runs
/// over more than one day.
String formatRange(DateTime start, DateTime end) {
  final sameDay = formatDate(start) == formatDate(end);
  return sameDay
      ? '${formatDate(start)}, ${formatTime(start)} - ${formatTime(end)}'
      : '${formatDate(start)}, ${formatTime(start)} - '
            '${formatDate(end)}, ${formatTime(end)}';
}

/// The parts of a calendar badge, e.g. (day: "20", month: "JAN").
({String day, String month}) dateBadge(DateTime moment) {
  final k = toKigali(moment);
  return (day: '${k.day}', month: _months[k.month - 1].toUpperCase());
}
