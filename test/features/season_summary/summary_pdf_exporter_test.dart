import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';
import 'package:mess_pilot/features/season_summary/presentation/helpers/summary_pdf_exporter.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_report.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

void main() {
  testWidgets('a multi-page report is rasterized into a multi-page PDF', (tester) async {
    final key = GlobalKey();
    const totals = SummaryTotalsEntity(meals: 6, mealDays: 2, mealRate: 10, mealCost: 60, depositCredit: 0, depositDebit: 0, depositNet: 0, shoppingTotal: 0, shoppingEntries: 0, remaining: -60);
    const summary = SeasonSummaryEntity(seasonName: 'July', seasonStart: null, seasonEnd: null, seasonStatus: 'running', messName: 'Green House', messAddress: '', member: null, totals: totals);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: RepaintBoundary(key: key, child: SummaryReport(summary: summary, meals: [for (var day = 1; day <= 80; day++) MealEntity(date: DateTime(2026, 7).add(Duration(days: day)), lunch: 1)], deposits: const [], costs: const [])),
          ),
        ),
      ),
    );
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final shared = (await tester.runAsync(() => SummaryPdfExporter.build(boundary)))!;

    expect(shared, isNotEmpty);
    expect(String.fromCharCodes(shared.take(5)), '%PDF-');
    final pages = RegExp(r'/Type\s*/Page(?![a-z])').allMatches(String.fromCharCodes(shared)).length;
    expect(pages, greaterThan(1), reason: '80 meal rows must flow onto several A4 pages');
  });
}
