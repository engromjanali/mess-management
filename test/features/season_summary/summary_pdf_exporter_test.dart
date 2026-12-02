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
    final progress = <(int, int)>[];
    final shared = (await tester.runAsync(() => SummaryPdfExporter.build(boundary, onProgress: (page, total) async => progress.add((page, total)))))!;

    expect(shared, isNotEmpty);
    expect(String.fromCharCodes(shared.take(5)), '%PDF-');
    final pages = RegExp(r'/Type\s*/Page(?![a-z])').allMatches(String.fromCharCodes(shared)).length;
    expect(pages, greaterThan(1), reason: '80 meal rows must flow onto several A4 pages');
    expect(progress, [for (var page = 1; page <= pages; page++) (page, pages)]);
  });

  group('paginate', () {
    test('keeps a short report on one page', () {
      expect(SummaryPdfExporter.paginate(height: 500, pageHeight: 800, breaks: const [100, 400], margin: 20), [(top: 0.0, height: 500.0)]);
    });

    test('ends each page at a row edge and covers the whole report', () {
      final breaks = [for (var row = 1; row <= 40; row++) row * 70.0];
      final slices = SummaryPdfExporter.paginate(height: 2828, pageHeight: 800, breaks: breaks, margin: 28);

      var top = 0.0;
      for (final slice in slices) {
        expect(slice.top, top);
        expect(slice.height, lessThanOrEqualTo(slice.top == 0 ? 800 : 772));
        if (slice != slices.last) expect(breaks, contains(slice.top + slice.height));
        top += slice.height;
      }
      expect(top, 2828);
    });

    test('cuts a block taller than a page where the page ends', () {
      expect(SummaryPdfExporter.paginate(height: 1000, pageHeight: 400, breaks: const []), [(top: 0.0, height: 400.0), (top: 400.0, height: 400.0), (top: 800.0, height: 200.0)]);
    });
  });
}
