import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';

/// Size tokens of a [StatCard]: a dense side-by-side card on compact devices
/// (two columns on a 360px phone) and width-based tiles on larger layouts. [StatCard.gridMainAxisExtent] derives the row height
/// from the same tokens, so the card never overflows or floats in extra space.
class _StatCardMetrics {
  const _StatCardMetrics({required this.padding, required this.chip, required this.icon, required this.gap, required this.valueSize, required this.labelSize, required this.radius, this.horizontal = false});

  final double padding;
  final double chip;
  final double icon;
  final double gap;
  final double valueSize;
  final double labelSize;
  final double radius;

  /// Icon chip beside the text (compact) instead of above it.
  final bool horizontal;

  static const _compact = _StatCardMetrics(padding: 12, chip: 32, icon: 18, gap: 10, valueSize: 17, labelSize: 11, radius: Dimensions.radiusLarge, horizontal: true);
  static const _medium = _StatCardMetrics(padding: 14, chip: 36, icon: 20, gap: 12, valueSize: 20, labelSize: 12, radius: Dimensions.radiusLarge);
  static const _wide = _StatCardMetrics(padding: 20, chip: 44, icon: 24, gap: 16, valueSize: 24, labelSize: 13, radius: Dimensions.radiusExtraLarge);

  /// Compact devices get the dense side-by-side card; wider layouts pick by
  /// the card's own [width].
  static _StatCardMetrics forWidth(double width, {required bool compact}) {
    if (compact) return _compact;
    return !width.isFinite || width >= 220 ? _wide : _medium;
  }

  /// Height of a card of these metrics: padding plus the one-line value and
  /// up to two label lines (beside the icon chip when [horizontal], else
  /// below it), with text sized by [textScale]. The line factors round up on
  /// purpose — a card that computes a hair too short overflows its extent.
  double height(double textScale) {
    final text = valueSize * 1.4 * textScale + 2 + labelSize * 1.45 * 2 * textScale;
    return padding * 2 + (horizontal ? math.max(chip, text) : chip + gap + text);
  }
}

/// A single dashboard metric (icon + value + label) as a flat card with a
/// tinted icon chip. Its proportions follow its own width (see
/// [_StatCardMetrics]); lay cards out with [StatCard.columnsFor] and
/// [StatCard.gridMainAxisExtent] so columns and row height match.
class StatCard extends StatelessWidget {
  const StatCard({required this.label, required this.value, required this.icon, required this.accent, this.onTap, super.key});

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;

  /// Phones and small tablets get denser slider cards.
  static bool isCompact(BuildContext context) => ResponsiveHelper.isMobile(context) || ResponsiveHelper.isSmallTab(context);

  /// Narrowest card that still reads well; below this a column is dropped.
  static const double minCardWidth = 148;

  /// How many columns fit [width] (spacing [spacing] between them). Phones
  /// keep every card at least [minCardWidth] wide, so a 360px screen gets two
  /// roomy columns instead of three cramped ones; wider layouts pack cards
  /// within [maxCardExtent].
  static int columnsFor(BuildContext context, double width, {double maxCardExtent = 200, double spacing = Dimensions.paddingSizeDefault}) {
    if (!width.isFinite || width <= 0) return 1;
    final byMax = math.max(1, (width / (maxCardExtent + spacing)).ceil());
    if (!isCompact(context)) return byMax;
    final byMin = math.max(1, ((width + spacing) / (minCardWidth + spacing)).floor());
    return math.min(byMax, byMin);
  }

  /// Row height for cards [cardWidth] wide (text scale included). On wider,
  /// non-compact layouts it is at least [regular].
  static double gridMainAxisExtent(BuildContext context, {double? cardWidth, double regular = 168}) {
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final height = _StatCardMetrics.forWidth(cardWidth ?? double.infinity, compact: isCompact(context)).height(textScale);
    return isCompact(context) ? height : math.max(regular, height);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final metrics = _StatCardMetrics.forWidth(constraints.maxWidth, compact: isCompact(context));
        final radius = BorderRadius.circular(metrics.radius);
        final chip = Container(
          width: metrics.chip,
          height: metrics.chip,
          decoration: BoxDecoration(color: accent.withValues(alpha: context.isDarkMode ? 0.22 : 0.12), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
          child: Icon(icon, color: accent, size: metrics.icon),
        );
        final valueText = FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, maxLines: 1, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: metrics.valueSize, color: colors.textPrimaryColor)),
        );
        final labelText = Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: metrics.labelSize, height: 1.3, color: colors.textSecondaryColor));
        return Material(
          color: colors.cardBackgroundColor,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.all(metrics.padding),
              decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: colors.borderColor.withValues(alpha: 0.6))),
              child: metrics.horizontal
                  ? Row(
                      children: [
                        chip,
                        const SizedBox(width: Dimensions.paddingSizeSmall),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [valueText, const SizedBox(height: 2), labelText],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [chip, valueText, labelText],
                    ),
            ),
          ),
        );
      },
    );
  }
}
