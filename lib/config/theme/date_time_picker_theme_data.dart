import 'package:date_time_picker_sheet/date_time_picker_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/custom_theme_colors.dart';
import 'package:mess_pilot/config/util/dimensions.dart';

/// The date and time picker's chrome: background like the app's other sheets, the
/// same corner radius, and a visible tile fill in both themes.
DateTimePickerThemeData dateTimePickerThemeData(CustomThemeColors colors) => DateTimePickerThemeData(
  surfaceColor: colors.backgroundColor,
  selectedColor: colors.primaryColor,
  onSelectedColor: Colors.white,
  sectionColor: colors.borderColor,
  containerRadius: Dimensions.radiusExtra2Large,
);
