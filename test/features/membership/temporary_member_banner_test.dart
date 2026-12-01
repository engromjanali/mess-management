import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/temporary_member_banner.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'bn', 'ar']) {
    testWidgets('fits a narrow phone with large $language text and calls onAdd', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var added = 0;

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        locale: Locale(language),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
        home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: TemporaryMemberBanner(onAdd: () => added++))),
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // Line 1: icon + title. Line 2: subtitle. Line 3: the button.
      final local = lookupAppLocalizations(Locale(language));
      final button = tester.getRect(find.byType(FilledButton));
      final subtitle = tester.getRect(find.text(local.temporaryMemberHint));
      expect(button.top, greaterThanOrEqualTo(subtitle.bottom));
      await tester.tap(find.byType(FilledButton));
      expect(added, 1);
    });
  }

  testWidgets('the add button is 32px tall', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: TemporaryMemberBanner(onAdd: () {})),
    ));
    expect(tester.getSize(find.byType(FilledButton)).height, 32);
  });
}
