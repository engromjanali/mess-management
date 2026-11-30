import 'package:date_time_picker_sheet/date_time_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// The app's single entry to the `date_time_picker_sheet` picker: a bottom
/// sheet on phones, a dialog on wide screens, with the app's translations.
///
/// Date-only fields use [showAppDatePicker] / [showAppDateRangePicker]; the
/// picker still shows its time wheels, and the time is dropped from the result.
class AppDateTimePicker {
  AppDateTimePicker._();

  /// Picks a date and time between [firstDate] and [lastDate] (inclusive).
  static Future<DateTime?> pickDateTime(BuildContext context, {required DateTime initial, required DateTime firstDate, required DateTime lastDate, String? title}) async {
    final result = await showDateTimePicker(
      _root(context),
      config: DateTimePickerConfig(initialStart: _clamp(initial, firstDate, lastDate), firstDate: firstDate, lastDate: lastDate, labels: _labels(context, title: title)),
    );
    return result?.start;
  }

  /// Picks a day between [firstDate] and [lastDate]; the result has no time.
  static Future<DateTime?> pickDate(BuildContext context, {required DateTime initial, required DateTime firstDate, required DateTime lastDate, String? title}) async {
    final picked = await pickDateTime(context, initial: initial, firstDate: DateUtils.dateOnly(firstDate), lastDate: lastDate, title: title);
    return picked == null ? null : DateUtils.dateOnly(picked);
  }

  /// Picks a range of days between [firstDate] and [lastDate]; the result has no times.
  static Future<DateTimeRange?> pickDateRange(BuildContext context, {DateTimeRange? initial, required DateTime firstDate, required DateTime lastDate}) async {
    final first = DateUtils.dateOnly(firstDate);
    final start = initial == null ? null : _clamp(DateUtils.dateOnly(initial.start), first, lastDate);
    final end = initial == null ? null : DateUtils.dateOnly(initial.end);
    final result = await showDateTimePicker(
      _root(context),
      config: DateTimePickerConfig(
        mode: DateTimePickerMode.range,
        initialStart: start,
        // The end must come after the start, so a one-day range ends late that day.
        initialEnd: end == null ? null : DateTime(end.year, end.month, end.day, 23, 59),
        firstDate: first,
        lastDate: lastDate,
        labels: _labels(context),
      ),
    );
    if (result == null) return null;
    return DateTimeRange(start: DateUtils.dateOnly(result.start), end: DateUtils.dateOnly(result.end ?? result.start));
  }

  // The package has no useRootNavigator option; its root context makes the sheet cover the bottom navigation bar.
  static BuildContext _root(BuildContext context) => Navigator.of(context, rootNavigator: true).context;

  static DateTime _clamp(DateTime value, DateTime first, DateTime last) => value.isBefore(first) ? first : (value.isAfter(last) ? last : value);

  static DateTimePickerLabels _labels(BuildContext context, {String? title}) {
    final local = context.local;
    return DateTimePickerLabels(
      title: title ?? local.dateTimePickerTitle,
      rangeTitle: local.dateTimePickerRangeTitle,
      subtitle: local.dateTimePickerSubtitle,
      startTime: local.dateTimePickerStartTime,
      endTime: local.dateTimePickerEndTime,
      now: local.dateTimePickerNow,
      cancel: local.cancel,
      confirm: local.confirm,
      startInPast: local.dateTimePickerPastTime,
      endNotAfterStart: local.dateTimePickerEndBeforeStart,
      previousYear: local.dateTimePickerPreviousYear,
      nextYear: local.dateTimePickerNextYear,
      validationFailed: local.actionFailed,
    );
  }
}
