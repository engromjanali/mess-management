import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_title.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_overall_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_header_card.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_member_balance_tile.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_overall_totals_grid.dart';

/// The manager's season overview: mess-wide totals, then every member's balance.
/// Tapping a member opens that member's own summary.
class SummaryOverallContent extends StatelessWidget {
  const SummaryOverallContent({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SeasonOverallBloc>();
    return BlocBuilder<SeasonOverallBloc, SeasonOverallState>(
      builder: (context, state) {
        final overall = state.overall;
        if (overall == null) {
          return state.status == SummaryLoadStatus.failed ? AppErrorState(error: state.error ?? '', onRetry: () => bloc.add(const SeasonOverallLoaded())) : const Center(child: AppLoader());
        }
        return RefreshIndicator(
          onRefresh: () async {
            final done = Completer<void>();
            bloc.add(SeasonOverallLoaded(done: done));
            await done.future;
          },
          child: AppPageScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: PageLayout.sidePadding(context), vertical: Dimensions.paddingSizeLarge),
            maxWidth: PageLayout.contentMaxWidth,
            children: [
              SummaryHeaderCard(summary: overall.mine, showMember: false),
              const SizedBox(height: Dimensions.paddingSizeLarge),
              SummaryOverallTotalsGrid(totals: overall.totals),
              SectionTitle(title: context.local.memberBalances, icon: Icons.groups_outlined),
              for (final balance in overall.members) ...[
                SummaryMemberBalanceTile(balance: balance, onTap: () => context.push(AppRoutes.seasonMemberSummaryFor(balance.member.id))),
                const SizedBox(height: Dimensions.paddingSizeSmall),
              ],
            ],
          ),
        );
      },
    );
  }
}
