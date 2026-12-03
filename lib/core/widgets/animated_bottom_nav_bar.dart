import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// A single destination in the [AnimatedBottomNavBar].
class BottomNavItem {
  const BottomNavItem({required this.icon, required this.activeIcon, required this.label, required this.onTap, this.profileImageUrl});

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final VoidCallback onTap;
  final String? profileImageUrl;
}

class AnimatedBottomNavBar extends StatelessWidget {
  const AnimatedBottomNavBar({required this.items, required this.currentIndex, required this.visible, super.key});

  final List<BottomNavItem> items;
  final int currentIndex;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    // Own layer: the blurred shadow and opacity animation repaint here, not with the tab content.
    return RepaintBoundary(
      child: IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        // Slide fully below the screen edge when hidden.
        offset: visible ? Offset.zero : const Offset(0, 2),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 240),
          opacity: visible ? 1 : 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, 0, Dimensions.paddingSizeLarge, Dimensions.paddingSizeDefault),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: ResponsiveHelper.smallMobile, maxHeight: 70),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall),
                  decoration: BoxDecoration(
                    color: colors.surfaceColor,
                    borderRadius: BorderRadius.circular(Dimensions.radiusExtra2Large),
                    border: Border.all(color: colors.borderColor),
                    boxShadow: [BoxShadow(color: colors.shadowColor, blurRadius: 20, offset: const Offset(0, 8))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < items.length; i++)
                        // The active cell may shrink (its label ellipsizes) so the bar fits 320px phones and long translations.
                        if (i == currentIndex) Flexible(child: _NavCell(item: items[i], active: true, isDeposit: i == 2)) else _NavCell(item: items[i], active: false, isDeposit: i == 2),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _NavCell extends StatelessWidget {
  const _NavCell({required this.isDeposit, required this.item, required this.active});
  final BottomNavItem item;
  final bool active;
  final bool isDeposit;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final color = active ? colors.primaryColor : colors.textSecondaryColor;

    return SizedBox(
      height: 40,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            padding:  EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault - (isDeposit ? 1.35 : 0)),
            decoration: BoxDecoration(color: active ? colors.primaryColor.withValues(alpha: 0.12) : Colors.transparent, borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                item.profileImageUrl == null
                    ? Icon(active ? item.activeIcon : item.icon, color: color, size: Dimensions.iconSizeDefault)
                    : _ProfileNavImage(imageUrl: item.profileImageUrl!, fallbackIcon: active ? item.activeIcon : item.icon),
                if (active) ...[
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Flexible(child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedSemiBold.copyWith(color: color, fontSize: Dimensions.fontSizeDefault))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileNavImage extends StatelessWidget {
  const _ProfileNavImage({required this.imageUrl, required this.fallbackIcon});
  final String imageUrl;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Container(
      width: 30,
      height: 30,
      padding: const EdgeInsets.all(1),
      decoration: const BoxDecoration(shape: BoxShape.circle),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.primaryColor),
      ),
      child: ClipOval(
        child: imageUrl.isEmpty
            ? ColoredBox(
                color: colors.primaryColor.withValues(alpha: 0.12),
                child: Icon(fallbackIcon, color: colors.primaryColor, size: Dimensions.iconSizeSmall),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                cacheWidth: 90,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                  color: colors.primaryColor.withValues(alpha: 0.12),
                  child: Icon(fallbackIcon, color: colors.primaryColor, size: Dimensions.iconSizeSmall),
                ),
              ),
      ),
    );
  }
}
