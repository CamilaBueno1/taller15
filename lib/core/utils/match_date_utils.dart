DateTime calendarDay(DateTime date, [int offset = 0]) =>
    DateTime(date.year, date.month, date.day + offset);

String _dateParameter(DateTime date) => date.toIso8601String().split('T').first;

Map<String, String> utcDateParameters(DateTime day) {
  final start = calendarDay(day).toUtc();
  final lastInstant = calendarDay(
    day,
    1,
  ).toUtc().subtract(const Duration(microseconds: 1));
  final exclusive = DateTime.utc(
    lastInstant.year,
    lastInstant.month,
    lastInstant.day + 1,
  );
  return {
    'dateFrom': _dateParameter(start),
    'dateTo': _dateParameter(exclusive),
  };
}
