import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/deposit/presentation/widgets/deposit_formatters.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';

/// The printable season report: details, totals and the attached records.
///
/// It always uses a light, fixed-width layout (never the app theme) so the
/// exported PDF looks the same in every theme and window size.
class SummaryReport extends StatelessWidget {
  const SummaryReport({required this.summary, required this.meals, required this.deposits, required this.costs, super.key});

  /// Size of an A4 sheet in logical pixels (96 per inch). Laid out at this width,
  /// the exported text prints at standard sizes: 14 here is 10.5 pt on paper.
  static const double width = 794;
  static const double pageHeight = 1122;

  /// Blank border of a page.
  static const double margin = 48;

  /// Marks a row after which the exported PDF may start a new page.
  static const Object pageBreakAfter = #summaryReportRow;

  final SeasonSummaryEntity summary;
  final List<MealEntity> meals;
  final List<DepositEntity> deposits;
  final List<CostEntity> costs;

  static const _ink = Color(0xFF1B1B1F);
  static const _muted = Color(0xFF5E5E66);
  static const _line = Color(0xFFD9D9DE);

  @override
  Widget build(BuildContext context) {
    final local = context.local;
    final totals = summary.totals;
    final member = summary.member;
    final start = summary.seasonStart;
    final end = summary.seasonEnd;
    final range = start == null ? '' : '${DepositFormatters.date(start)} – ${end == null ? local.statusRunning : DepositFormatters.date(end)}';
    final hasAttachments = meals.isNotEmpty || deposits.isNotEmpty || costs.isNotEmpty;
    // The reader's system text size is for the app; a printed page keeps its own.
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: width,
        constraints: const BoxConstraints(minHeight: pageHeight),
        color: Colors.white,
        padding: const EdgeInsets.all(margin),
        child: DefaultTextStyle(
          style: const TextStyle(fontSize: 14, height: 1.35, color: _ink),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(local.seasonSummary, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(summary.messName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              if (summary.messAddress.isNotEmpty) Text(summary.messAddress, style: const TextStyle(color: _muted)),
              Text('${summary.seasonName}  ·  $range', style: const TextStyle(color: _muted)),
              if (member != null) ...[const SizedBox(height: 10), Text(member.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)), Text(_role(context, member.role), style: const TextStyle(color: _muted))],
              const SizedBox(height: 18),
              _row(local.meals, DepositFormatters.plainAmount(totals.meals)),
              _row(local.mealRate, DepositFormatters.taka(totals.mealRate)),
              _row(local.summaryMealCost, DepositFormatters.taka(totals.mealCost)),
              _row(local.deposits, DepositFormatters.taka(totals.depositNet)),
              _row(local.summaryShopping, DepositFormatters.taka(totals.shoppingTotal)),
              _row(local.uiRemaining, DepositFormatters.signedTaka(totals.remaining), bold: true, last: true),
              if (hasAttachments) ...[
                const SizedBox(height: 22),
                Text(local.summaryAttachedRecords, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                if (meals.isNotEmpty) _section(local.meals, [for (final (i, m) in meals.indexed) _row(DepositFormatters.date(m.date), DepositFormatters.plainAmount(m.total), note: '${DepositFormatters.plainAmount(m.breakfast)} + ${DepositFormatters.plainAmount(m.lunch)} + ${DepositFormatters.plainAmount(m.dinner)}', last: i == meals.length - 1)]),
                if (deposits.isNotEmpty) _section(local.deposits, [for (final (i, d) in deposits.indexed) _row(DepositFormatters.date(d.date), DepositFormatters.signedTaka(d.amount), note: d.note, last: i == deposits.length - 1)]),
                if (costs.isNotEmpty) _section(local.summaryShopping, [for (final (i, c) in costs.indexed) _row(DepositFormatters.date(c.date), DepositFormatters.taka(c.total), note: c.items.map((item) => item.product).join(', '), last: i == costs.length - 1)]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> rows) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)), ...rows]),
  );

  Widget _row(String label, String value, {String? note, bool bold = false, bool last = false}) {
    final weight = bold ? FontWeight.w700 : FontWeight.w400;
    return MetaData(
      metaData: pageBreakAfter,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        // The last row of a block ends it; a line there would only trail off.
        decoration: last ? null : const BoxDecoration(border: Border(bottom: BorderSide(color: _line))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(label, style: TextStyle(fontWeight: weight)), if (note != null && note.isNotEmpty) Text(note, style: const TextStyle(fontSize: 12, color: _muted))],
              ),
            ),
            const SizedBox(width: 12),
            Text(value, style: TextStyle(fontWeight: weight)),
          ],
        ),
      ),
    );
  }

  String _role(BuildContext context, String role) => switch (role) {
    'manager' => context.local.roleManager,
    'acting_manager' => context.local.roleActingManager,
    _ => context.local.roleMember,
  };
}
