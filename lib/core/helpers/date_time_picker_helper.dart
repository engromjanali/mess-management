import 'package:date_time_picker_sheet/date_time_picker_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// The app's single entry to the `date_time_picker_sheet` picker: a bottom
/// sheet on phones, a dialog on wide screens, with the app's translations.
/// Date fields show only the calendar, time fields only the wheels.
class AppDateTimePicker {
  AppDateTimePicker._();

  /// Picks a date and time between [firstDate] and [lastDate] (inclusive).
  static Future<DateTime?> pickDateTime(BuildContext context, {required DateTime initial, required DateTime firstDate, required DateTime lastDate, String? title}) async {
    final result = await _show(
      context,
      config: DateTimePickerConfig(initialStart: _clamp(initial, firstDate, lastDate), firstDate: firstDate, lastDate: lastDate, labels: _labels(context, title: title)),
    );
    return result?.start;
  }

  /// Picks a day between [firstDate] and [lastDate]; the result is at midnight.
  static Future<DateTime?> pickDate(BuildContext context, {required DateTime initial, required DateTime firstDate, required DateTime lastDate, String? title}) async {
    final first = DateUtils.dateOnly(firstDate);
    final result = await _show(
      context,
      config: DateTimePickerConfig(pickerType: DateTimePickerType.date, initialStart: _clamp(DateUtils.dateOnly(initial), first, lastDate), firstDate: first, lastDate: lastDate, labels: _labels(context, dateTitle: title)),
    );
    return result?.start;
  }

  /// Picks a range of days between [firstDate] and [lastDate]; a one-day range is allowed.
  static Future<DateTimeRange?> pickDateRange(BuildContext context, {required DateTime firstDate, required DateTime lastDate, DateTimeRange? initial}) async {
    final first = DateUtils.dateOnly(firstDate);
    final result = await _show(
      context,
      config: DateTimePickerConfig(
        mode: DateTimePickerMode.range,
        pickerType: DateTimePickerType.date,
        initialStart: initial == null ? null : _clamp(DateUtils.dateOnly(initial.start), first, lastDate),
        initialEnd: initial == null ? null : DateUtils.dateOnly(initial.end),
        firstDate: first,
        lastDate: lastDate,
        labels: _labels(context),
      ),
    );
    if (result == null) return null;
    return DateTimeRange(start: result.start, end: result.end ?? result.start);
  }

  /// Picks a time on [initial]'s day; the day itself does not change.
  static Future<DateTime?> pickTime(BuildContext context, {required DateTime initial, String? title}) async {
    final result = await _show(
      context,
      // allowPast: the day can be an old record's date.
      config: DateTimePickerConfig(pickerType: DateTimePickerType.time, initialStart: initial, allowPast: true, labels: _labels(context, timeTitle: title)),
    );
    return result?.start;
  }

  /// A bottom sheet on phones and a dialog on wide screens, on the root navigator so
  /// it covers the bottom navigation bar. Colors come from the app theme.
  static Future<DateTimePickerResult?> _show(BuildContext context, {required DateTimePickerConfig config}) =>
      showDateTimePicker(context, config: config, useRootNavigator: true);

  static DateTime _clamp(DateTime value, DateTime first, DateTime last) => value.isBefore(first) ? first : (value.isAfter(last) ? last : value);

  static DateTimePickerLabels _labels(BuildContext context, {String? title, String? dateTitle, String? timeTitle}) {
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
      dateTitle: dateTitle ?? local.dateTimePickerDateTitle,
      dateRangeTitle: local.dateTimePickerDateRangeTitle,
      dateSubtitle: local.dateTimePickerDateSubtitle,
      timeTitle: timeTitle ?? local.dateTimePickerTimeTitle,
      timeSubtitle: local.dateTimePickerTimeSubtitle,
      dateInPast: local.dateTimePickerPastDate,
    );
  }
}
