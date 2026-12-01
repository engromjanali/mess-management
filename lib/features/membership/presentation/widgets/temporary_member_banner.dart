import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// Banner at the top of the manager's member list: explains temporary members
/// and adds one with [onAdd].
class TemporaryMemberBanner extends StatelessWidget {
  const TemporaryMemberBanner({super.key, required this.onAdd});

  final VoidCallback onAdd;

  // 32px tall with tighter padding, like the home screen's compact buttons.
  static const _compactButton = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(0, Dimensions.buttonHeightSmall)),
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault)),
    visualDensity: VisualDensity.standard,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final accent = colors.primaryColor;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: context.isDarkMode ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Line 1: icon + title.
            Row(
              children: [
                // Sized to the title line, not a large avatar block.
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: accent.withValues(alpha: context.isDarkMode ? 0.22 : 0.12), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
                  child: Icon(Icons.person_add_alt_rounded, color: accent, size: 18),
                ),
                const SizedBox(width: Dimensions.paddingSizeSmall),
                Expanded(child: Text(context.local.addTemporaryMember, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor))),
              ],
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            // Line 2: subtitle. Line 3: add button.
            Text(context.local.temporaryMemberHint, maxLines: 4, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor, height: 1.3)),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                style: _compactButton,
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(context.local.add, maxLines: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
