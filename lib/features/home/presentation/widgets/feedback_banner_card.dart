import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// A compact card inviting users to share feedback about the app.
class FeedbackBannerCard extends StatelessWidget {
  const FeedbackBannerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final radius = BorderRadius.circular(Dimensions.radiusExtraLarge);

    return Material(
      color: colors.cardBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: colors.borderColor.withValues(alpha: 0.6))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.feedback),
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: colors.primaryColor.withValues(alpha: context.isDarkMode ? 0.22 : 0.12), borderRadius: BorderRadius.circular(Dimensions.radiusLarge)),
                child: Icon(Icons.auto_awesome_rounded, color: colors.primaryColor, size: 22),
              ),
              const SizedBox(width: Dimensions.paddingSizeDefault),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(context.local.feedbackBannerTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor))),
                        const SizedBox(width: Dimensions.paddingSizeSmall),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: colors.primaryColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
                          child: Text(context.local.feedbackNew, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 10, color: colors.primaryColor)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(context.local.feedbackBannerSubtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor, height: 1.3)),
                  ],
                ),
              ),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Icon(Icons.chevron_right_rounded, color: colors.textHintColor),
            ],
          ),
        ),
      ),
    );
  }
}
