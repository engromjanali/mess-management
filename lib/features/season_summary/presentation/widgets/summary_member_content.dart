import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/deposit/presentation/widgets/deposit_formatters.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_entity.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_event.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_detail_section.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_header_card.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_record_row.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_totals_grid.dart';

/// The summary of one member (the signed-in user, or a member a manager opened):
/// header, totals and collapsed record lists that load when opened.
class SummaryMemberContent extends StatelessWidget {
  const SummaryMemberContent({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SeasonSummaryBloc>();
    return BlocBuilder<SeasonSummaryBloc, SeasonSummaryState>(
      builder: (context, state) {
        final summary = state.summary;
        if (summary == null) {
          return state.status == SummaryLoadStatus.failed ? AppErrorState(error: state.error ?? '', onRetry: () => bloc.add(const SeasonSummaryLoaded())) : const Center(child: AppLoader());
        }
        final local = context.local;
        return RefreshIndicator(
          onRefresh: () async {
            final done = Completer<void>();
            bloc.add(SeasonSummaryLoaded(done: done));
            await done.future;
          },
          child: AppPageScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), Dimensions.paddingSizeLarge, PageLayout.sidePadding(context), 96),
            maxWidth: PageLayout.contentMaxWidth,
            children: [
              SummaryHeaderCard(summary: summary),
              const SizedBox(height: Dimensions.paddingSizeLarge),
              SummaryTotalsGrid(totals: summary.totals),
              const SizedBox(height: Dimensions.paddingSizeLarge),
              SummaryDetailSection<MealEntity>(
                title: '${local.meals} · ${local.summaryDays(summary.totals.mealDays)}',
                icon: Icons.restaurant_rounded,
                detail: state.meals,
                onOpen: () => bloc.add(const SeasonSummaryDetailRequested(SummarySection.meals)),
                itemBuilder: (context, meal) => SummaryRecordRow(
                  title: DepositFormatters.date(meal.date),
                  subtitle: '${DepositFormatters.plainAmount(meal.breakfast)} + ${DepositFormatters.plainAmount(meal.lunch)} + ${DepositFormatters.plainAmount(meal.dinner)}',
                  trailing: DepositFormatters.plainAmount(meal.total),
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),
              SummaryDetailSection<DepositEntity>(
                title: local.deposits,
                icon: Icons.account_balance_wallet_outlined,
                detail: state.deposits,
                onOpen: () => bloc.add(const SeasonSummaryDetailRequested(SummarySection.deposits)),
                itemBuilder: (context, deposit) => SummaryRecordRow(
                  title: DepositFormatters.date(deposit.date),
                  subtitle: deposit.note,
                  trailing: DepositFormatters.signedTaka(deposit.amount),
                  trailingColor: deposit.isCredit ? context.customThemeColors.successColor : context.customThemeColors.errorColor,
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),
              SummaryDetailSection<CostEntity>(
                title: local.summaryShopping,
                icon: Icons.shopping_basket_outlined,
                detail: state.costs,
                onOpen: () => bloc.add(const SeasonSummaryDetailRequested(SummarySection.costs)),
                itemBuilder: (context, cost) => SummaryRecordRow(
                  title: DepositFormatters.date(cost.date),
                  subtitle: cost.items.map((item) => item.product).join(', '),
                  trailing: DepositFormatters.taka(cost.total),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
