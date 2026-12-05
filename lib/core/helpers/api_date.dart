/// A calendar date from the API (`2026-12-05T00:00:00Z`) as that day here.
///
/// It names a day, not a moment, so its zone is not converted: converting would
/// show the day before to anyone west of UTC. Moments (`created_at`) are the
/// opposite: parse those and call `toLocal()`.
DateTime parseApiDay(String value) {
  final day = DateTime.parse(value);
  return DateTime(day.year, day.month, day.day);
}

/// [parseApiDay], or null when [value] isn't a date.
DateTime? tryParseApiDay(Object? value) {
  if (value is! String) return null;
  final day = DateTime.tryParse(value);
  return day == null ? null : DateTime(day.year, day.month, day.day);
}
