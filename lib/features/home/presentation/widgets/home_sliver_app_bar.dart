import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/assets/assets.gen.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/notification_icon_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_formatters.dart';
import 'package:mess_pilot/features/home/presentation/widgets/membership_menu_button.dart';
import 'package:mess_pilot/features/membership/domain/entities/membership_status_entity.dart';

/// Expanding colored phone app bar: avatar + name + season name (opens the
/// mess/season switcher), notification and messenger actions, and the
/// meal/deposit/balance glass cards inside the expanded hero.
class HomeSliverAppBar extends StatelessWidget {
  const HomeSliverAppBar({required this.userName, required this.currentSeasonName, required this.expandedHeight, required this.myTotalMeal, required this.myDeposit, required this.myRemaining, this.showStats = true, this.photoUrl, this.membership, this.hasSwitch = false, super.key});

  final String userName;
  final String currentSeasonName;
  final String? photoUrl;
  final MembershipSummaryEntity? membership;
  final bool hasSwitch;
  final double expandedHeight;
  final bool showStats;
  final double myTotalMeal;
  final double myDeposit;
  final double myRemaining;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final topInset = MediaQuery.paddingOf(context).top;
    final maximumHeight = expandedHeight + topInset;

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: expandedHeight,
      backgroundColor: colors.primaryDarkColor,
      foregroundColor: Colors.black,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: const Border(),
      actions: [
        NotificationIconButton(color: Colors.black, visualDensity: VisualDensity.compact),
        IconButton(
          tooltip: context.local.shareOpinion,
          visualDensity: VisualDensity.compact,
          onPressed: () => context.go(AppRoutes.opinions),
          icon: Assets.images.svg.messenger.svg(width: Dimensions.iconSizeSmall, height: Dimensions.iconSizeSmall, colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn)),
        ),
        const SizedBox(width: Dimensions.paddingSizeExtraSmall),
      ],
      flexibleSpace: _HeaderBackground(userName: userName, photoUrl: photoUrl, seasonName: membership?.seasonName ?? currentSeasonName, expandedHeight: maximumHeight, showStats: showStats, myTotalMeal: myTotalMeal, myDeposit: myDeposit, myRemaining: myRemaining, membership: membership, hasSwitch: hasSwitch),
    );
  }
}

/// Gradient hero content: identity row + meal/deposit/balance glass cards.
class _HeaderBackground extends StatelessWidget {
  const _HeaderBackground({required this.userName, required this.seasonName, required this.expandedHeight, required this.showStats, required this.myTotalMeal, required this.myDeposit, required this.myRemaining, this.photoUrl, this.membership, this.hasSwitch = false});

  final String userName;
  final String? photoUrl;
  final String seasonName;
  final double expandedHeight;
  final bool showStats;
  final double myTotalMeal;
  final double myDeposit;
  final double myRemaining;
  final MembershipSummaryEntity? membership;
  final bool hasSwitch;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [colors.primaryDarkColor, colors.primaryColor, colors.primaryLightColor]),
      ),
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(top: -70, right: -45, child: _DecorativeCircle(size: 190, color: Colors.white.withValues(alpha: 0.08))),
            Positioned(bottom: -85, left: -70, child: _DecorativeCircle(size: 180, color: colors.secondaryColor.withValues(alpha: 0.20))),
            OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: MediaQuery.sizeOf(context).width,
              maxWidth: MediaQuery.sizeOf(context).width,
              minHeight: expandedHeight,
              maxHeight: expandedHeight,
              child: Padding(
                padding: EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, MediaQuery.paddingOf(context).top + Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge, 0),
                child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Identity(userName: userName, photoUrl: photoUrl, seasonName: seasonName, membership: membership, hasSwitch: hasSwitch),
                        const Spacer(),
                        if (showStats)
                          Row(
                            children: [
                              for (var i = 0; i < 3; i++) ...[
                                if (i > 0) const SizedBox(width: Dimensions.paddingSizeSmall),
                                Expanded(
                                  child: _HeroStatCard(
                                    label: switch (i) { 0 => context.local.uiMyTotalMeal, 1 => context.local.uiMyDeposit, _ => context.local.uiMyRemaining },
                                    value: switch (i) { 0 => DashboardFormatters.number(myTotalMeal), 1 => DashboardFormatters.taka(myDeposit), _ => DashboardFormatters.taka(myRemaining) },
                                  ),
                                ),
                              ],
                            ],
                          ),
                        const SizedBox(height: Dimensions.paddingSizeDefault),
                      ],
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar + name over the season name with a switcher chevron.
class _Identity extends StatelessWidget {
  const _Identity({required this.userName, required this.seasonName, this.photoUrl, this.membership, this.hasSwitch = false});

  final String userName;
  final String seasonName;
  final String? photoUrl;
  final MembershipSummaryEntity? membership;
  final bool hasSwitch;

  String get _initials {
    final parts = userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = photoUrl?.trim() ?? '';
    final fallback = Text(_initials, style: AppTextStyles.sfProRoundedBold.copyWith(color: Colors.black, fontSize: Dimensions.fontSizeDefault));
    final imageSize = (38 * MediaQuery.devicePixelRatioOf(context)).round();

    return MembershipMenuButton(
      padding: EdgeInsets.zero,
      fallbackSeasonName: seasonName,
      fallbackImageUrl: membership?.messImageUrl,
      fallbackHasSwitch: hasSwitch,
      maxSeasonChars: 100,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(1),
            decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.08), shape: BoxShape.circle),
            foregroundDecoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.black12)),
            alignment: Alignment.center,
            child: imageUrl.isEmpty ? fallback : ClipOval(child: Image.network(imageUrl, width: 38, height: 38, fit: BoxFit.cover, cacheWidth: imageSize, cacheHeight: imageSize, errorBuilder: (_, _, _) => Center(child: fallback))),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(userName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Colors.black)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(seasonName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.black)),
                    ),
                    Icon(Icons.keyboard_arrow_down_rounded, size: Dimensions.iconSizeDefault, color: Colors.black),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Stat card shown in the expanded app bar.
class _HeroStatCard extends StatelessWidget {
  const _HeroStatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.black87)),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, maxLines: 1, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: Colors.black)),
          ),
        ],
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(child: Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle)));
}
