import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_report.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

const _summary = SeasonSummaryEntity(
  seasonName: 'July',
  seasonStart: null,
  seasonEnd: null,
  seasonStatus: 'running',
  messName: 'Green House',
  messAddress: 'Mirpur 10',
  member: SummaryMemberEntity(id: '1', name: 'Alice', role: 'member', joinedAt: null, active: true),
  totals: SummaryTotalsEntity(meals: 6, mealDays: 2, mealRate: 10, mealCost: 60, depositCredit: 100, depositDebit: 0, depositNet: 100, shoppingTotal: 0, shoppingEntries: 0, remaining: 40),
);

void main() {
  for (final language in ['en', 'bn', 'ar']) {
    testWidgets('report renders totals and only the attached records ($language, large text)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)), child: child!),
          home: Scaffold(
            body: SingleChildScrollView(
              child: SummaryReport(summary: _summary, meals: [MealEntity(date: DateTime(2026, 7), lunch: 6)], deposits: [DepositEntity(id: '1', memberId: '1', memberName: 'Alice', amount: 100, date: DateTime(2026, 7, 2), note: 'First deposit')], costs: const []),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Green House'), findsOneWidget);
      expect(find.text('First deposit'), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);
    });
  }

  testWidgets('the last row of each block of the report has no divider under it', (tester) async {
    final deposits = [for (var day = 1; day <= 3; day++) DepositEntity(id: '$day', memberId: '1', memberName: 'Mia', amount: 100, date: DateTime(2026, 7, day))];
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: SummaryReport(summary: _summary, meals: const [], deposits: deposits, costs: const []))),
    ));
    final rows = tester.widgetList<Container>(find.descendant(of: find.byWidgetPredicate((w) => w is MetaData && w.metaData == SummaryReport.pageBreakAfter), matching: find.byType(Container)));
    final ruled = [for (final row in rows) row.decoration != null];
    // Six totals rows then three deposits: only the last of each block is without a line.
    expect(ruled, [true, true, true, true, true, false, true, true, false]);
  });
}
