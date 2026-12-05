import 'package:mess_pilot/core/assets/fonts.gen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/custom_theme_colors.dart';
import 'package:mess_pilot/config/theme/date_time_picker_theme_data.dart';
import 'package:mess_pilot/config/util/dimensions.dart';

/// Dark theme data configuration
ThemeData darkThemeData = ThemeData(
  fontFamily: FontFamily.sFProRounded,
  useMaterial3: true,
  // Keep the 40px button / field heights on desktop and web too (the adaptive default is compact there).
  visualDensity: VisualDensity.standard,
  brightness: Brightness.dark,

  // Color scheme
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF35C57F),
    brightness: Brightness.dark,
    primary: const Color(0xFF35C57F),
    secondary: const Color(0xFF4CAF50),
    error: const Color(0xFFEF5350),
    surface: const Color(0xFF1E1E1E),
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onError: Colors.white,
    onSurface: Colors.white,
  ),

  // Scaffold
  scaffoldBackgroundColor: const Color(0xFF121212),

  // AppBar
  appBarTheme: const AppBarTheme(
    centerTitle: true,
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: Color(0xFF1E1E1E),
    foregroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    iconTheme: IconThemeData(color: Colors.white),
    shape: Border(bottom: BorderSide(color: Color(0xFF424242))),
  ),

  // Card
  cardTheme: CardThemeData(
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    color: const Color(0xFF2C2C2C),
  ),

  // Elevated Button
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF35C57F),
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
      foregroundColor: const Color(0xFF35C57F),
      minimumSize: const Size(0, Dimensions.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  ),

  // Outlined Button
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFF35C57F),
      side: const BorderSide(color: Color(0xFF35C57F)),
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
    fillColor: const Color(0xFF2C2C2C),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFF424242)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFF424242)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFF35C57F), width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFEF5350)),
    ),
    isDense: true,
    constraints: const BoxConstraints(minHeight: Dimensions.textFieldHeight),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  ),

  // Dialog
  dialogTheme: DialogThemeData(
    backgroundColor: const Color(0xFF1E1E1E),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusExtra2Large + 4)),
    insetPadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge, vertical: Dimensions.paddingSizeExtraLarge24),
  ),

  // Divider
  dividerColor: const Color(0xFF616161),

  // Icon
  iconTheme: const IconThemeData(color: Color(0xFFB0B0B0)),

  // Custom theme extensions
  extensions: <ThemeExtension<dynamic>>[CustomThemeColors.dark(), dateTimePickerThemeData(CustomThemeColors.dark())],
);
