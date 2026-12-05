import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
// ignore: deprecated_member_use
import 'package:flutter_localizations/flutter_localizations.dart' as framework show GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations, LocalizationsDelegate;
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

/// Every localization delegate the app needs.
///
/// What [AppLocalizations.localizationsDelegates] carries depends on the Flutter
/// version: the framework's (`flutter_localizations`) delegates up to 3.50.1,
/// the `material_ui` ones from 3.50.2. Both kinds are needed, so both are listed
/// here. Widgets from `material_ui` / `cupertino_ui` look up those packages' own
/// localization types. Packages still built on the framework's Material library
/// (such as `country_code_picker`) look up the framework's, and without them their
/// sheets and dialogs may not open.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  ...AppLocalizations.localizationsDelegates,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  // ignore: deprecated_member_use
  framework.GlobalMaterialLocalizations.delegate,
  // ignore: deprecated_member_use
  framework.GlobalCupertinoLocalizations.delegate,
];
