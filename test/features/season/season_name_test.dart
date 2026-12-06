import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/features/season/domain/entities/season_entity.dart';
import 'package:mess_pilot/features/season/presentation/widgets/season_form_sheet.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:mess_pilot/features/season/presentation/widgets/season_formatters.dart';

void main() {
  test('A season is named for its start month and a repeat is numbered', () {
    expect(SeasonFormatters.nameFor(DateTime(2026, 11, 30), const []), 'Nov-2026');
    expect(SeasonFormatters.nameFor(DateTime(2026, 11), const ['Nov-2026']), 'Nov-2026(2)');
    expect(SeasonFormatters.nameFor(DateTime(2026, 11), const ['nov-2026', 'NOV-2026(2)']), 'Nov-2026(3)');
  });

  test('The suggestions are the start month and the next, across a year end', () {
    expect(SeasonFormatters.suggestions(DateTime(2026, 11, 20), const []), ['Nov-2026', 'Dec-2026']);
    expect(SeasonFormatters.suggestions(DateTime(2026, 12), const ['Dec-2026']), ['Dec-2026(2)', 'Jan-2027']);
  });

  testWidgets('The new season form starts with an empty name and offers suggestions below it', (tester) async {
    final now = DateTime.now();
    final taken = SeasonFormatters.nameFor(now, const []);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: SeasonForm(sources: [SeasonEntity(id: '1', name: taken, startDate: DateTime(now.year, now.month))], defaultSourceId: '1', onSubmit: (_) async => null),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);
    expect(find.text('Suggested names'), findsOneWidget);
    expect(find.text('$taken(2)'), findsOneWidget);
    await tester.tap(find.text('$taken(2)'));
    await tester.pump();
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, '$taken(2)');
  });
}
