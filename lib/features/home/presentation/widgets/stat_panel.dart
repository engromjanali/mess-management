import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_header_row.dart';

/// One metric of the dashboard: label, formatted value, icon and accent color.
class StatPanelItem {
  const StatPanelItem(this.label, this.value, this.icon, this.accent);

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
}

/// A single surface with a titled header and its metrics laid out as a dense
/// grid of icon + label + value cells, instead of one bordered card per metric.
/// Used by the tablet & desktop dashboards.
///
/// The caller passes [columns] (see [columnsFor]) rather than the panel
/// measuring itself, so it stays valid inside an [IntrinsicHeight].
class StatPanel extends StatelessWidget {
  const StatPanel({required this.title, required this.icon, required this.items, required this.columns, super.key});

  static const double _minCellWidth = 150;
  static const double _gap = Dimensions.paddingSizeLarge;

  final String title;
  final IconData icon;
  final List<StatPanelItem> items;
  final int columns;

  /// How many cells fit a panel of [panelWidth] (its padding excluded).
  static int columnsFor(double panelWidth, int itemCount) {
    final inner = panelWidth - Dimensions.paddingSizeLarge * 2;
    return ((inner + _gap) / (_minCellWidth + _gap)).floor().clamp(1, itemCount < 1 ? 1 : itemCount);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final rows = [for (var i = 0; i < items.length; i += columns) items.sublist(i, i + columns > items.length ? items.length : i + columns)];

    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: colors.cardBackgroundColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
        border: Border.all(color: colors.borderColor.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeaderRow(title: title, icon: icon),
          for (final row in rows) ...[
            const SizedBox(height: Dimensions.paddingSizeLarge),
            Row(
              children: [
                for (var i = 0; i < columns; i++) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  Expanded(child: i < row.length ? _StatCell(item: row[i]) : const SizedBox.shrink()),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.item});

  final StatPanelItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: item.accent.withValues(alpha: context.isDarkMode ? 0.22 : 0.12), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
          child: Icon(item.icon, size: Dimensions.iconSizeDefault, color: item.accent),
        ),
        const SizedBox(width: Dimensions.paddingSizeDefault),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor)),
              Text(item.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimaryColor)),
            ],
          ),
        ),
      ],
    );
  }
}
