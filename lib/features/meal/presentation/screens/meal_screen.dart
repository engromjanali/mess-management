import 'package:mess_pilot/core/widgets/refresh_on_request.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/core/widgets/auth_ready_builder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/screen_matres_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/core/widgets/app_footer.dart';
import 'package:mess_pilot/core/widgets/home_back_button.dart';
import 'package:mess_pilot/core/widgets/pill_tab_bar.dart';
import 'package:mess_pilot/core/widgets/segmented_tab_bar.dart';
import 'package:mess_pilot/core/widgets/stat_card.dart';
import 'package:mess_pilot/core/widgets/stat_card_slider.dart';

import 'package:mess_pilot/features/home/presentation/widgets/animated_entrance.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_formatters.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_top_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_title.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_entity.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_bloc.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_event.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_state.dart';
import 'package:mess_pilot/features/meal/presentation/screens/meal_entry_screen.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_admin_panel.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_formatters.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_history_list.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_request_tab.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_today_card.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_week_chart.dart';
import 'package:mess_pilot/features/poll/presentation/widgets/meal_poll_section.dart';

/// Responsive meal tracker screen (phone / tablet / desktop).
///
/// * **Members** — only their own meals ("Mine").
/// * **Manager / acting manager** — a `Manage meals / Add meal / Mine` switch to
///   record meals for any member and still see their own meals.
/// * **Tablet / desktop** — centered, capped content.
class MealScreen extends StatelessWidget {
  const MealScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  Widget build(BuildContext context) {
    // Wait for the auth role to resolve so the manager tab content
    // (MealAdminBloc) loads once with the real role.
    return AuthReadyBuilder(
      builder: (context) => BlocProvider<MealBloc>(
        create: (_) => getIt<MealBloc>()..add(const MealEvent.load()),
        child: RefreshOnRequest(route: AppRoutes.mealsMine, onRefresh: (context) => context.read<MealBloc>().add(const MealEvent.refresh()), child: _MealView(initialTab: initialTab)),
      ),
    );
  }
}

enum MealTab { manage, add, mine, request, list }

MealTab _mealTabFromParam(String? value) {
  switch (value) {
    case 'add':
      return MealTab.add;
    case 'mine':
      return MealTab.mine;
    case 'request':
      return MealTab.request;
    case 'list':
      return MealTab.list;
    case 'manage':
    default:
      return MealTab.manage;
  }
}

class _MealView extends StatefulWidget {
  const _MealView({this.initialTab});

  final String? initialTab;

  @override
  State<_MealView> createState() => _MealViewState();
}

class _MealViewState extends State<_MealView> {
  late MealTab _tab;
  final _summaryRowController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tab = _mealTabFromParam(widget.initialTab);
  }

  @override
  void didUpdateWidget(covariant _MealView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tab = _mealTabFromParam(widget.initialTab);
    }
  }

  @override
  void dispose() {
    _summaryRowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showWebAppBar = ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context);
    final canManage = context.watch<RoleCubit>().state.canManage;
    final content = canManage ? _managerContent() : _memberContent();

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
      appBar: showWebAppBar ? null : AppBar(leading: const HomeBackButton(), title: Text(context.local.meals)),
      body: Column(
        children: [
          // Single fixed-type slot so crossing the responsive breakpoint never
          // remounts the content subtree (which would re-run its blocs).
          showWebAppBar ? const DashboardTopBar(active: DashboardSection.meals) : const SizedBox.shrink(),
          Expanded(child: content),
        ],
      ),
    );
  }

  void _selectTab(MealTab tab) {
    setState(() => _tab = tab);
    final route = switch (tab) {
      MealTab.manage => AppRoutes.mealsManage,
      MealTab.add => AppRoutes.mealsAdd,
      MealTab.mine => AppRoutes.mealsMine,
      MealTab.request => AppRoutes.mealsRequest,
      MealTab.list => AppRoutes.mealsListTab,
    };
    context.go(route);
    // Meals may have changed in Manage/Add meals, so reload dependent views.
    if (tab == MealTab.mine) context.read<MealBloc>().add(const MealEvent.refresh());
  }

  /// Tab switch over both tabs; [IndexedStack] keeps each tab's scroll and
  /// filters when switching back and forth.
  Widget _managerContent() {
    return Column(
      children: [
        Align(alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), Dimensions.paddingSizeLarge, PageLayout.sidePadding(context), Dimensions.paddingSizeExtraLarge),
              child: SegmentedTabBar<MealTab>(
                tabs: [
                  PillTab(value: MealTab.manage, label: context.local.manageMeals),
                  PillTab(value: MealTab.add, label: context.local.addMeal),
                  PillTab(value: MealTab.mine, label: context.local.mine),
                  PillTab(value: MealTab.request, label: context.local.mealRequestTab),
                  PillTab(value: MealTab.list, label: context.local.uiMealList),
                ],
                selected: _tab,
                onChanged: _selectTab,
              ),
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(index: _tab.index, children: [_ManageTab(), _AddMealTab(), _MineTab(controller: _summaryRowController), MealRequestTab(), _MealListTab()]),
        ),
      ],
    );
  }

  Widget _memberContent() {
    final selected = _tab == MealTab.request ? MealTab.request : MealTab.mine;
    return Column(
      children: [
        Align(alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), Dimensions.paddingSizeLarge, PageLayout.sidePadding(context), Dimensions.paddingSizeExtraLarge),
              child: SegmentedTabBar<MealTab>(
                tabs: [
                  PillTab(value: MealTab.mine, label: context.local.mine),
                  PillTab(value: MealTab.request, label: context.local.mealRequestTab),
                ],
                selected: selected,
                onChanged: _selectTab,
              ),
            ),
          ),
        ),
        Expanded(child: IndexedStack(index: selected == MealTab.request ? 1 : 0, children: [_MineTab(controller: _summaryRowController), MealRequestTab()])),
      ],
    );
  }
}



/// Admin tab: record, edit and delete meals for any member on any date.
class _ManageTab extends StatelessWidget {
  const _ManageTab();

  @override
  Widget build(BuildContext context) {
    return _MealTabScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MealAdminPanel(showHeading: false),
          SizedBox(height: context.bottomPadding),
        ],
      ),
    );
  }
}

/// Admin tab: full meal list (replaces the old "view all" arrow button).
class _MealListTab extends StatelessWidget {
  const _MealListTab();

  @override
  Widget build(BuildContext context) {
    return _MealTabScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MealAdminPanel(showViewAll: false),
          SizedBox(height: context.bottomPadding),
        ],
      ),
    );
  }
}

/// Admin tab: add meals for all members for a selected day.
class _AddMealTab extends StatelessWidget {
  const _AddMealTab();

  @override
  Widget build(BuildContext context) {
    return const MealEntryScreen(embedded: true);
  }
}

/// The signed-in user's own meals — the only view for members, and the
/// "Mine" tab for admins.
class _MineTab extends StatelessWidget {
  const _MineTab({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MealBloc, MealState>(
      builder: (context, state) {
        return state.when(
          initial: _loading,
          loading: _loading,
          error: (message) => _ErrorView(message: message),
          loaded: (overview, refreshing) => Stack(
            children: [
              _MealBody(overview: overview, summaryRowController: controller),
              // Background reload (tab switch / pull-to-refresh) keeps the data shown.
              if (refreshing) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
            ],
          ),
        );
      },
    );
  }

  Widget _loading() => const Center(child: AppLoader());
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppErrorState(error: message, onRetry: () => context.read<MealBloc>().add(const MealEvent.load()));
  }
}

class _MealBody extends StatelessWidget {
  const _MealBody({required this.overview, required this.summaryRowController});
  final MealOverviewEntity overview;
  final ScrollController summaryRowController;

  List<_Stat> _summary(BuildContext context) {
    final c = context.customThemeColors;
    return [
      _Stat('My Meals', MealFormatters.count(overview.totalMeals), Icons.restaurant_menu_rounded, c.primaryColor),
      _Stat(context.local.mealRate, DashboardFormatters.taka(overview.mealRate), Icons.sell_rounded, c.secondaryColor),
      _Stat('My Cost', DashboardFormatters.taka(overview.mealCost), Icons.account_balance_wallet_rounded, c.infoColor),
      _Stat('Avg / Day', overview.averagePerDay.toStringAsFixed(1), Icons.trending_up_rounded, c.successColor),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = overview.dayFor(now);

    // Read-only for everyone: a manager edits meals from the Manage meals tab.
    Widget todayCard() => AnimatedEntrance(
      child: MealTodayCard(today: today, mealRate: overview.mealRate),
    );

    Widget weekChart() => AnimatedEntrance(
      delay: const Duration(milliseconds: 80),
      child: MealWeekChart(days: overview.weekEndingOn(now)),
    );

    Widget history() => MealHistoryList(days: overview.recentFirst, mealRate: overview.mealRate);

    return RefreshIndicator(
      onRefresh: () async {
        final bloc = context.read<MealBloc>()..add(const MealEvent.refresh());
        // Keep the pull-to-refresh spinner until the reload actually finishes.
        await bloc.stream.firstWhere((state) => state is! MealLoaded || !state.refreshing);
      },
      child: _MealTabScroll(
        physics: const AlwaysScrollableScrollPhysics(),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const MealPollSection(),
                const SizedBox(height: Dimensions.paddingSizeDefault),
                SectionTitle(
                  title: context.local.mealSummary,
                  icon: Icons.insights_rounded,
                  trailing: StatRowScrollArrows(controller: summaryRowController, strideBuilder: (viewport) => StatCardSlider.strideFor(context, viewport, maxCardWidth: 220)),
                ),
                _SummaryGrid(stats: _summary(context), controller: summaryRowController),
                const SizedBox(height: Dimensions.paddingSizeSmall),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SectionTitle(title: context.local.uiToday, icon: Icons.today_rounded),
                            todayCard(),
                            const SizedBox(height: Dimensions.paddingSizeLarge),
                            weekChart(),
                          ],
                        ),
                      ),
                      const SizedBox(width: Dimensions.paddingSizeLarge),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SectionTitle(title: context.local.uiHistory, icon: Icons.history_rounded),
                            history(),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  SectionTitle(title: context.local.uiToday, icon: Icons.today_rounded),
                  todayCard(),
                  const SizedBox(height: Dimensions.paddingSizeLarge),
                  weekChart(),
                  SectionTitle(title: context.local.uiHistory, icon: Icons.history_rounded),
                  history(),
                ],
                SizedBox(height: context.bottomPadding),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Centered, width-capped scrolling tab body. On desktop the footer sits at
/// the bottom of the screen even when the content is short.
class _MealTabScroll extends StatelessWidget {
  const _MealTabScroll({required this.child, this.physics});

  final Widget child;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context);
    return LayoutBuilder(
      builder: (context, viewportConstraints) => SingleChildScrollView(
        physics: physics,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: isDesktop ? viewportConstraints.maxHeight : viewportConstraints.maxHeight),
              child: Align(alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
                  child: Padding(padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), context.watch<RoleCubit>().state.canManage ? 0 : Dimensions.paddingSizeLarge, PageLayout.sidePadding(context), Dimensions.paddingSizeLarge), child: child),
                ),
              ),
            ),
            if (ResponsiveHelper.isDesktop(context)) const AppFooter(),
          ],
        ),
      ),
    );
  }
}

/// Width-adaptive summary metric grid (reuses the dashboard's [StatCard]).
class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.stats, required this.controller});
  final List<_Stat> stats;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return StatCardSlider(
      maxCardWidth: 220,
      regularExtent: 150,
      controller: controller,
      overlayArrows: false,
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final stat = stats[index];
        return AnimatedEntrance(
          delay: Duration(milliseconds: 50 * index),
          child: StatCard(label: stat.label, value: stat.value, icon: stat.icon, accent: stat.accent),
        );
      },
    );
  }
}

class _Stat {
  const _Stat(this.label, this.value, this.icon, this.accent);
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
}
