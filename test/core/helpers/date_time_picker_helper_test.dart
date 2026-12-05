import 'dart:async';

import 'package:date_time_picker_sheet/date_time_picker_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/date_time_picker_helper.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

void main() {
  for (final (size, frame) in [(const Size(320, 640), DateTimePickerSheet), (const Size(1280, 800), DateTimePickerDialog)]) {
    testWidgets('The date and time picker opens in every language and theme at ${size.width.toInt()} wide', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        for (final locale in AppLocalizations.supportedLocales) {
          late BuildContext context;
          await tester.pumpWidget(MaterialApp(
            key: ValueKey((locale, theme.brightness)),
            theme: theme,
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
            home: Scaffold(body: Builder(builder: (value) {
              context = value;
              return const SizedBox();
            })),
          ));
          await tester.pumpAndSettle();
          final now = DateTime.now();
          unawaited(AppDateTimePicker.pickDateTime(context, initial: now.add(const Duration(hours: 1)), firstDate: now, lastDate: now.add(const Duration(days: 120))));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$locale ${theme.brightness}');
          expect(find.byType(frame), findsOneWidget);
          final style = Theme.of(tester.element(find.byType(DateTimePicker))).extension<DateTimePickerThemeData>();
          expect(style?.surfaceColor, context.customThemeColors.backgroundColor);
        }
      }
    });
  }
}
