import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/features/home/domain/entities/dashboard_entity.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_formatters.dart';
import 'package:mess_pilot/features/notice/domain/entities/notice_entity.dart' as notice_entity;

/// The currently pinned notice on a clean surface card with a primary accent
/// strip, or an empty hint when nothing is pinned.
class PinnedNoticeCard extends StatelessWidget {
  const PinnedNoticeCard({required this.notice, super.key});

  final NoticeEntity? notice;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final notice = this.notice;
    final radius = BorderRadius.circular(Dimensions.radiusExtraLarge);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: colors.cardBackgroundColor, borderRadius: radius, border: Border.all(color: colors.borderColor.withValues(alpha: 0.6))),
      child: ClipRRect(
        borderRadius: radius,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: colors.primaryColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                      Row(
                        children: [
                          Icon(Icons.push_pin_rounded, size: Dimensions.iconSizeSmall, color: colors.primaryColor),
                          const SizedBox(width: Dimensions.paddingSizeSmall),
                          Expanded(child: Text(context.local.uiPinnedNotice, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.primaryColor))),
                          if (notice != null) Text(notice.noticeId, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textHintColor)),
                        ],
                      ),
                      const SizedBox(height: Dimensions.paddingSizeDefault),
                      if (notice == null)
                        Text(context.local.uiNoNoticePinnedRightNow, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textSecondaryColor))
                      else ...[
                        Text(notice.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimaryColor)),
                        const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                        Text(notice.description, maxLines: ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context) ? 5 : 3, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textSecondaryColor, height: 1.45)),
                        const SizedBox(height: Dimensions.paddingSizeDefault),
                        Row(
                          children: [
                            Icon(Icons.schedule_rounded, size: Dimensions.fontSizeDefault, color: colors.textHintColor),
                            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                            Expanded(
                              child: Text(DashboardFormatters.noticeTime(notice.createdAt), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textHintColor)),
                            ),
                            Material(
                              color: colors.primaryColor.withValues(alpha: 0.10),
                              shape: const CircleBorder(),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => context.go(AppRoutes.getNoticeDetailsRoute(notice.noticeId), extra: notice_entity.NoticeEntity(id: notice.noticeId, title: notice.title, description: notice.description, createdAt: notice.createdAt, pinned: true)),
                                child: SizedBox(width: 30, height: 30, child: Icon(Icons.arrow_forward_rounded, size: Dimensions.iconSizeSmall + 2, color: colors.primaryColor)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
