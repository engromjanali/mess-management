import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// The shared look of a section heading: a small tinted icon chip, a bold
/// title and an optional [trailing] widget. Used by [SectionTitle] and
/// [PinnedSectionHeader] so inline and pinned headings match.
class SectionHeaderRow extends StatelessWidget {
  const SectionHeaderRow({required this.title, this.icon, this.trailing, super.key});

  final String title;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(color: colors.primaryColor.withValues(alpha: context.isDarkMode ? 0.22 : 0.12), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
            child: Icon(icon, size: Dimensions.iconSizeSmall, color: colors.primaryColor),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
        ],
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimaryColor)),
        ),
        ?trailing,
      ],
    );
  }
}
