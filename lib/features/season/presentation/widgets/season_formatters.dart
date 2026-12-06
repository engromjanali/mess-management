import 'package:intl/intl.dart';

/// Display helpers for seasons.
class SeasonFormatters {
  SeasonFormatters._();

  static final DateFormat _date = DateFormat('d MMM yyyy', 'en_US');
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  static String date(DateTime date) => _date.format(date);

  /// `Nov-2026` for a season starting in [date]'s month, or `Nov-2026(2)`, `(3)`...
  /// when [taken] already has it. The same rule as the backend's auto-created seasons.
  static String nameFor(DateTime date, Iterable<String> taken) {
    final base = '${_months[date.month - 1]}-${date.year}';
    final used = {for (final name in taken) name.trim().toLowerCase()};
    var name = base;
    for (var copy = 2; used.contains(name.toLowerCase()); copy++) {
      name = '$base($copy)';
    }
    return name;
  }

  /// The names offered for a season starting on [start]: its month, then the next.
  static List<String> suggestions(DateTime start, Iterable<String> taken) => [nameFor(start, taken), nameFor(DateTime(start.year, start.month + 1), taken)];
}
