import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/stat_card.dart';
import 'package:mess_pilot/features/deposit/presentation/widgets/deposit_formatters.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_overall_entity.dart';

/// The season-wide totals as stat cards.
class SummaryOverallTotalsGrid extends StatelessWidget {
  const SummaryOverallTotalsGrid({required this.totals, super.key});

  final OverallTotalsEntity totals;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final local = context.local;
    final cards = [
      StatCard(label: local.members, value: '${totals.members}', icon: Icons.groups_outlined, accent: colors.primaryColor),
      StatCard(label: local.totalMeals, value: DepositFormatters.plainAmount(totals.totalMeals), icon: Icons.restaurant_rounded, accent: colors.infoColor),
      StatCard(label: local.mealRate, value: DepositFormatters.taka(totals.mealRate), icon: Icons.local_offer_outlined, accent: colors.secondaryColor),
      StatCard(label: local.totalCost, value: DepositFormatters.taka(totals.totalCost), icon: Icons.receipt_long_outlined, accent: colors.warningColor),
      StatCard(label: local.deposits, value: DepositFormatters.taka(totals.depositNet), icon: Icons.account_balance_wallet_outlined, accent: colors.successColor),
      StatCard(label: local.summaryMessBalance, value: DepositFormatters.signedTaka(totals.messBalance), icon: Icons.savings_outlined, accent: totals.messBalance < 0 ? colors.errorColor : colors.successColor),
      StatCard(label: local.fundBalance, value: DepositFormatters.signedTaka(totals.fundBalance), icon: Icons.volunteer_activism_outlined, accent: colors.infoColor),
      StatCard(label: local.summaryDueMembers, value: '${totals.dueMembers}', icon: Icons.warning_amber_rounded, accent: totals.dueMembers > 0 ? colors.errorColor : colors.successColor),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = StatCard.columnsFor(context, constraints.maxWidth);
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: columns,
          mainAxisSpacing: Dimensions.paddingSizeDefault,
          crossAxisSpacing: Dimensions.paddingSizeDefault,
          mainAxisExtent: StatCard.gridMainAxisExtent(context, cardWidth: (constraints.maxWidth - Dimensions.paddingSizeDefault * (columns - 1)) / columns),
          children: cards,
        );
      },
    );
  }
}
