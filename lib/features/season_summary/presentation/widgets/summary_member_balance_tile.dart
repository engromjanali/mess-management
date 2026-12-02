import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/app_user_avatar.dart';
import 'package:mess_pilot/features/deposit/presentation/widgets/deposit_formatters.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_overall_entity.dart';

/// One member of the manager's list: name, meals and deposit, and what they have left.
class SummaryMemberBalanceTile extends StatelessWidget {
  const SummaryMemberBalanceTile({required this.balance, required this.onTap, super.key});

  final MemberBalanceEntity balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final member = balance.member;
    final owes = balance.remaining < 0;
    return Material(
      color: colors.cardBackgroundColor,
      borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
      child: InkWell(
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(Dimensions.radiusLarge), border: Border.all(color: colors.borderColor)),
          child: Row(
            children: [
              AppUserAvatar(name: member.name, photoUrl: member.photoUrl, radius: 20),
              const SizedBox(width: Dimensions.paddingSizeDefault),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 15, color: colors.textPrimaryColor)),
                    Text(
                      '${context.local.meals} ${DepositFormatters.plainAmount(balance.meals)} · ${context.local.deposits} ${DepositFormatters.taka(balance.deposit)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: 12, color: colors.textSecondaryColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Text(DepositFormatters.signedTaka(balance.remaining), maxLines: 1, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 15, color: owes ? colors.errorColor : colors.successColor)),
              Icon(Icons.chevron_right_rounded, color: colors.textHintColor),
            ],
          ),
        ),
      ),
    );
  }
}
