import 'package:mess_pilot/core/assets/fonts.gen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/custom_theme_colors.dart';
import 'package:mess_pilot/config/theme/date_time_picker_theme_data.dart';
import 'package:mess_pilot/config/util/dimensions.dart';

/// Light theme data configuration
ThemeData lightThemeData = ThemeData(
  fontFamily: FontFamily.sFProRounded,
  useMaterial3: true,
  // Keep the 40px button / field heights on desktop and web too (the adaptive default is compact there).
  visualDensity: VisualDensity.standard,
  brightness: Brightness.light,

  // Color scheme
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF1FA463),
    primary: const Color(0xFF1FA463),
    secondary: const Color(0xFF4CAF50),
    error: const Color(0xFFE53935),
    surface: const Color(0xFFFFFFFF),
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onError: Colors.white,
    onSurface: const Color(0xFF212121),
  ),

  // Scaffold
  scaffoldBackgroundColor: const Color(0xFFF5F5F5),

  // AppBar
  appBarTheme: const AppBarTheme(
    centerTitle: true,
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: Color(0xFFFFFFFF),
    foregroundColor: Color(0xFF212121),
    surfaceTintColor: Colors.transparent,
    iconTheme: IconThemeData(color: Color(0xFF212121)),
    shape: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
  ),

  // Card
  cardTheme: CardThemeData(
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    color: Colors.white,
  ),

  // Elevated Button
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF1FA463),
      foregroundColor: Colors.white,
      minimumSize: const Size(0, Dimensions.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      elevation: 2,
    ),
  ),

  // Text Button
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: const Color(0xFF1FA463),
      minimumSize: const Size(0, Dimensions.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  ),

  // Outlined Button
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFF1FA463),
      side: const BorderSide(color: Color(0xFF1FA463)),
      minimumSize: const Size(0, Dimensions.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  ),

  // Filled Button
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, Dimensions.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  ),

  // Input Decoration
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFF1FA463), width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFE53935)),
    ),
    isDense: true,
    constraints: const BoxConstraints(minHeight: Dimensions.textFieldHeight),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  ),

  // Dialog
  dialogTheme: DialogThemeData(
    backgroundColor: const Color(0xFFFFFFFF),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusExtra2Large + 4)),
    insetPadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge, vertical: Dimensions.paddingSizeExtraLarge24),
  ),

  // Divider
  dividerColor: const Color(0xFFBDBDBD),

  // Icon
  iconTheme: const IconThemeData(color: Color(0xFF757575)),

  // Custom theme extensions
  extensions: <ThemeExtension<dynamic>>[CustomThemeColors.light(), dateTimePickerThemeData(CustomThemeColors.light())],
);
