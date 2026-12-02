import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/core/widgets/auth_ready_builder.dart';
import 'package:mess_pilot/core/widgets/home_back_button.dart';
import 'package:mess_pilot/core/widgets/pill_tab_bar.dart';
import 'package:mess_pilot/core/widgets/segmented_tab_bar.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_overall_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_event.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_export_button.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_member_content.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_overall_content.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_scaffold.dart';

/// The season summary.
///
/// * **Member** — their own summary of the current season.
/// * **Manager / acting manager** — two tabs: *Overall* (mess-wide totals and
///   every member's balance; tap one to open that member) and *Mine* (their own
///   summary, since a manager is a member too).
class SeasonSummaryScreen extends StatelessWidget {
  const SeasonSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthReadyBuilder(
      builder: (context) => BlocBuilder<RoleCubit, UserRole>(
        buildWhen: (prev, curr) => prev.canManage != curr.canManage,
        builder: (context, role) => MultiBlocProvider(
          key: ValueKey(role.canManage),
          providers: [
            BlocProvider<SeasonSummaryBloc>(create: (_) => getIt<SeasonSummaryBloc>()..add(const SeasonSummaryLoaded())),
            if (role.canManage) BlocProvider<SeasonOverallBloc>(create: (_) => getIt<SeasonOverallBloc>()..add(const SeasonOverallLoaded())),
          ],
          child: _SeasonSummaryView(isManager: role.canManage),
        ),
      ),
    );
  }
}

enum _SummaryTab { overall, mine }

class _SeasonSummaryView extends StatefulWidget {
  const _SeasonSummaryView({required this.isManager});

  final bool isManager;

  @override
  State<_SeasonSummaryView> createState() => _SeasonSummaryViewState();
}

class _SeasonSummaryViewState extends State<_SeasonSummaryView> {
  _SummaryTab _tab = _SummaryTab.overall;

  bool get _showingOverall => widget.isManager && _tab == _SummaryTab.overall;

  @override
  Widget build(BuildContext context) {
    final local = context.local;
    return SummaryScaffold(
      title: local.seasonSummary,
      leading: const HomeBackButton(),
      actions: [IconButton(tooltip: local.refresh, icon: const Icon(Icons.refresh_rounded), onPressed: _refresh)],
      body: Column(
        children: [
          if (widget.isManager)
            Padding(
              padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), Dimensions.paddingSizeLarge, PageLayout.sidePadding(context), 0),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: PageLayout.contentMaxWidth),
                  child: SegmentedTabBar<_SummaryTab>(
                    tabs: [PillTab(value: _SummaryTab.overall, label: local.summaryOverall), PillTab(value: _SummaryTab.mine, label: local.mine)],
                    selected: _tab,
                    onChanged: (value) => setState(() => _tab = value),
                  ),
                ),
              ),
            ),
          Expanded(child: _showingOverall ? const SummaryOverallContent() : const SummaryMemberContent()),
        ],
      ),
      // Exporting belongs to a single member's summary, not the overview.
      floatingActionButton: _showingOverall ? null : const SummaryExportButton(),
    );
  }

  void _refresh() => _showingOverall ? context.read<SeasonOverallBloc>().add(const SeasonOverallLoaded()) : context.read<SeasonSummaryBloc>().add(const SeasonSummaryLoaded());
}
