import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/stat_card.dart';
import 'package:mess_pilot/features/deposit/presentation/widgets/deposit_formatters.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';

/// The member's season totals as stat cards.
class SummaryTotalsGrid extends StatelessWidget {
  const SummaryTotalsGrid({required this.totals, super.key});

  final SummaryTotalsEntity totals;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final local = context.local;
    final owes = totals.remaining < 0;
    final cards = [
      StatCard(label: local.meals, value: DepositFormatters.plainAmount(totals.meals), icon: Icons.restaurant_rounded, accent: colors.primaryColor),
      StatCard(label: local.mealRate, value: DepositFormatters.taka(totals.mealRate), icon: Icons.local_offer_outlined, accent: colors.infoColor),
      StatCard(label: local.summaryMealCost, value: DepositFormatters.taka(totals.mealCost), icon: Icons.receipt_long_outlined, accent: colors.warningColor),
      StatCard(label: local.deposits, value: DepositFormatters.taka(totals.depositNet), icon: Icons.account_balance_wallet_outlined, accent: colors.successColor),
      StatCard(label: local.summaryShopping, value: DepositFormatters.taka(totals.shoppingTotal), icon: Icons.shopping_basket_outlined, accent: colors.secondaryColor),
      StatCard(label: local.uiRemaining, value: DepositFormatters.signedTaka(totals.remaining), icon: Icons.savings_outlined, accent: owes ? colors.errorColor : colors.successColor),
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
