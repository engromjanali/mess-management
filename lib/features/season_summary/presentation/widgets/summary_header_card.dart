import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/app_user_avatar.dart';
import 'package:mess_pilot/features/deposit/presentation/widgets/deposit_formatters.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';

/// Who the summary is about (member) and where (mess and season).
class SummaryHeaderCard extends StatelessWidget {
  const SummaryHeaderCard({required this.summary, this.showMember = true, super.key});

  final SeasonSummaryEntity summary;

  /// Hide the member block (the manager's overview is about the whole mess).
  final bool showMember;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final local = context.local;
    final member = showMember ? summary.member : null;
    final start = summary.seasonStart;
    final end = summary.seasonEnd;
    final range = start == null ? '' : '${DepositFormatters.date(start)} – ${end == null ? local.statusRunning : DepositFormatters.date(end)}';
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(color: colors.cardBackgroundColor, borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge), border: Border.all(color: colors.borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (member != null) ...[
            Row(
              children: [
                AppUserAvatar(name: member.name, photoUrl: member.photoUrl, radius: 24),
                const SizedBox(width: Dimensions.paddingSizeDefault),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(member.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 18, color: colors.textPrimaryColor)),
                      Text(
                        [_role(context, member.role), if (member.joinedAt != null) local.joinedOn(DepositFormatters.date(member.joinedAt!))].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: 13, color: colors.textSecondaryColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(height: Dimensions.paddingSizeExtraLarge * 2, color: colors.dividerColor),
          ],
          Row(
            children: [
              Icon(Icons.home_work_outlined, size: 20, color: colors.primaryColor),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Expanded(child: Text(summary.messName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 15, color: colors.textPrimaryColor))),
            ],
          ),
          if (summary.messAddress.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(summary.messAddress, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: 13, color: colors.textSecondaryColor))),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Text('${summary.seasonName}  ·  $range', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: 13, color: colors.textSecondaryColor)),
        ],
      ),
    );
  }

  String _role(BuildContext context, String role) => switch (role) {
    'manager' => context.local.roleManager,
    'acting_manager' => context.local.roleActingManager,
    _ => context.local.roleMember,
  };
}
