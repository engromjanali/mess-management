import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_header_row.dart';

/// A section title that stays pinned to the top of the viewport while its
/// content scrolls beneath it. Used via [SliverPersistentHeader].
class PinnedSectionHeader extends SliverPersistentHeaderDelegate {
  PinnedSectionHeader({required this.title, this.icon, this.trailing, this.horizontalPadding = Dimensions.paddingSizeLarge});

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final double horizontalPadding;

  static const double _height = 52;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    // Fade in a subtle background + shadow only once the header is pinned and
    // content is scrolling underneath it.
    final pinned = (overlapsContent || shrinkOffset > 0);

    return _PinnedHeaderContent(title: title, icon: icon, trailing: trailing, pinned: pinned, horizontalPadding: horizontalPadding);
  }

  @override
  bool shouldRebuild(covariant PinnedSectionHeader oldDelegate) {
    return oldDelegate.title != title || oldDelegate.icon != icon || oldDelegate.trailing != trailing || oldDelegate.horizontalPadding != horizontalPadding;
  }
}

/// The visible part of the header as a real widget so theme changes rebuild
/// it through normal inherited-widget dependencies (delegates do not).
class _PinnedHeaderContent extends StatelessWidget {
  const _PinnedHeaderContent({required this.title, this.icon, this.trailing, required this.pinned, required this.horizontalPadding});

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final bool pinned;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      decoration: BoxDecoration(
        color: pinned ? context.theme.scaffoldBackgroundColor : context.theme.scaffoldBackgroundColor.withValues(alpha: 0),
        boxShadow: pinned ? [BoxShadow(color: colors.shadowColor, blurRadius: 8, offset: const Offset(0, 4))] : null,
      ),
      alignment: AlignmentDirectional.centerStart,
      child: SectionHeaderRow(title: title, icon: icon, trailing: trailing),
    );
  }
}
