import 'package:date_time_picker_sheet/date_time_picker_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/assets/fonts.gen.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
// The picker package reads the framework's Theme, not material_ui's forked one,
// so its sheet otherwise renders with the fallback framework theme (wrong colors).
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show ColorScheme, Colors, showDialog, showModalBottomSheet, Theme, ThemeData, ThemeExtension;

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
  static Future<DateTimeRange?> pickDateRange(BuildContext context, {DateTimeRange? initial, required DateTime firstDate, required DateTime lastDate}) async {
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

  /// Presents the picker the way the package does (dialog on wide screens,
  /// sheet otherwise) but under the app's theme, mirrored onto the framework's
  /// [legacy.ThemeData] so the package resolves its colors correctly.
  static Future<DateTimePickerResult?> _show(BuildContext context, {required DateTimePickerConfig config}) {
    final root = _root(context);
    final asDialog = MediaQuery.sizeOf(root).width >= 600;
    if (asDialog) {
      return legacy.showDialog<DateTimePickerResult>(context: root, builder: (_) => _themed(context, DateTimePickerDialog(config: config)));
    }
    return legacy.showModalBottomSheet<DateTimePickerResult>(
      context: root,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: legacy.Colors.transparent,
      builder: (_) => _themed(context, DateTimePickerSheet(config: config)),
    );
  }

  static Widget _themed(BuildContext context, Widget child) {
    final colors = context.customThemeColors;
    final theme = legacy.ThemeData(
      useMaterial3: true,
      fontFamily: FontFamily.sFProRounded,
      brightness: context.isDarkMode ? Brightness.dark : Brightness.light,
      colorScheme: legacy.ColorScheme(
        brightness: context.isDarkMode ? Brightness.dark : Brightness.light,
        primary: colors.primaryColor,
        onPrimary: legacy.Colors.white,
        secondary: colors.secondaryColor,
        onSecondary: legacy.Colors.white,
        error: colors.errorColor,
        onError: legacy.Colors.white,
        surface: colors.backgroundColor,
        onSurface: colors.textPrimaryColor,
      ),
      scaffoldBackgroundColor: colors.backgroundColor,
    ).copyWith(
      extensions: <legacy.ThemeExtension>[
        // Mirror the app's sheet chrome: background like the app's other sheets,
        // the same corner radius, and a visible tile fill (the picker's own
        // default is the framework disabled color, which is invisible in dark).
        DateTimePickerThemeData(surfaceColor: colors.backgroundColor, sectionColor: colors.borderColor, containerRadius: Dimensions.radiusExtra2Large),
      ],
    );
    return legacy.Theme(data: theme, child: child);
  }

  // The package has no useRootNavigator option; its root context makes the sheet cover the bottom navigation bar.
  static BuildContext _root(BuildContext context) => Navigator.of(context, rootNavigator: true).context;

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
