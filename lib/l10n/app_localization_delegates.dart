import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations, LocalizationsDelegate;
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

/// Every localization delegate the app needs.
///
/// The generated [AppLocalizations.localizationsDelegates] only carries the
/// framework's (`flutter_localizations`) Material and Cupertino delegates.
/// Widgets from `material_ui` / `cupertino_ui` look up those packages' own
/// localization types, so their delegates are added too, or built-in texts
/// (date picker, back button tooltips, …) fall back in Bengali and Arabic.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  ...AppLocalizations.localizationsDelegates,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
