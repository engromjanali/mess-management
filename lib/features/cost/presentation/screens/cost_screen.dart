import 'dart:math' as math;

import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/core/widgets/auth_ready_builder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/extensions/screen_matres_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/core/widgets/app_dialog.dart';
import 'package:mess_pilot/core/widgets/app_footer.dart';
import 'package:mess_pilot/core/widgets/home_back_button.dart';
import 'package:mess_pilot/core/widgets/pill_tab_bar.dart';
import 'package:mess_pilot/core/widgets/segmented_tab_bar.dart';

import 'package:mess_pilot/features/home/presentation/widgets/animated_entrance.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_top_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_title.dart';
import 'package:mess_pilot/core/widgets/stat_card.dart';
import 'package:mess_pilot/core/widgets/stat_card_slider.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/presentation/bloc/cost_bloc.dart';
import 'package:mess_pilot/features/cost/presentation/bloc/cost_event.dart';
import 'package:mess_pilot/features/cost/presentation/bloc/cost_state.dart';
import 'package:mess_pilot/features/cost/presentation/widgets/cost_entry_form.dart';
import 'package:mess_pilot/features/cost/presentation/widgets/cost_filter_bar.dart';
import 'package:mess_pilot/features/cost/presentation/widgets/cost_formatters.dart';
import 'package:mess_pilot/features/cost/presentation/widgets/cost_tile.dart';

/// Cost (bazar) screen — the active season's shopping entries.
///
/// * **Manager / acting manager** — two tabs: *Cost List* (browse, edit, delete) and
///   *Cost Entry* (record a new Cost with multiple products).
/// * **Member** — the read-only *Cost List* only.
class CostScreen extends StatelessWidget {
  const CostScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Wait for the auth role to resolve so the screen loads once with the
    // real role instead of loading as member and reloading on role arrival.
    return AuthReadyBuilder(
      builder: (context) => BlocProvider<CostBloc>(
        create: (_) => getIt<CostBloc>()..add(CostEvent.started(isAdmin: context.read<RoleCubit>().state.canManage)),
        child: const _CostView(),
      ),
    );
  }
}

enum _CostTab { list, entry }

class _CostView extends StatefulWidget {
  const _CostView();

  @override
  State<_CostView> createState() => _CostViewState();
}

class _CostViewState extends State<_CostView> {
  _CostTab _tab = _CostTab.list;
  final _summaryRowController = ScrollController();

  @override
  void dispose() {
    _summaryRowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showWebAppBar = ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context);

    return BlocListener<RoleCubit, UserRole>(
      listenWhen: (prev, curr) => prev != curr,
      listener: (context, role) {
        setState(() => _tab = _CostTab.list);
        context.read<CostBloc>().add(CostEvent.started(isAdmin: role.canManage));
      },
      child: Scaffold(
        backgroundColor: context.theme.scaffoldBackgroundColor,
        endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
        appBar: showWebAppBar ? null : AppBar(
          leading: const HomeBackButton(),
          title: Text(context.local.cost),
          actions: [IconButton(tooltip: context.local.refresh, icon: const Icon(Icons.refresh_rounded), onPressed: () => context.read<CostBloc>().add(const CostEvent.refresh()))],
        ),
        body: Column(
          children: [
            // Single fixed-type slot so crossing the responsive breakpoint
            // never remounts the content subtree (tab/filter/form state).
            showWebAppBar ? const DashboardTopBar(active: DashboardSection.cost) : const SizedBox.shrink(),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  /// The list / entry tabs for the current state (no top bar).
  Widget _content() {
    return BlocConsumer<CostBloc, CostState>(
      listener: (context, state) {
        state.maybeWhen(
          loaded: (costs, summary, seasonName, members, isAdmin, saving, justSaved, isLoading) {
            if (justSaved) {
              setState(() => _tab = _CostTab.list);
              context.showSuccessSnackBar(context.local.costSaved);
            }
          },
          error: (message) => context.showErrorSnackBar(message),
          orElse: () {},
        );
      },
      builder: (context, state) {
        return state.maybeWhen(
          loading: () => const Center(child: AppLoader()),
          error: (message) => _ErrorView(message: message),
          loaded: (costs, summary, seasonName, members, isAdmin, saving, _, isLoading) {
            final tab = isAdmin ? _tab : _CostTab.list;
            return Stack(
              children: [
                Column(
                  children: [
                    if (isAdmin)
                      Align(alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), Dimensions.paddingSizeLarge, PageLayout.sidePadding(context), 0),
                            child: SegmentedTabBar<_CostTab>(
                              tabs: [PillTab(value: _CostTab.list, label: context.local.costList), PillTab(value: _CostTab.entry, label: context.local.costEntry)],
                              selected: tab,
                              onChanged: (t) => setState(() => _tab = t),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: tab == _CostTab.list
                          ? _ListTab(costs: costs, summary: summary, seasonName: seasonName, isAdmin: isAdmin, members: members, summaryRowController: _summaryRowController)
                          : _EntryTab(members: members),
                    ),
                  ],
                ),
                if (saving || isLoading) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
              ],
            );
          },
          orElse: () => const Center(child: AppLoader()),
        );
      },
    );
  }
}



// ─────────────────────────────────────────────────────────────────────────
// List tab
// ─────────────────────────────────────────────────────────────────────────

class _ListTab extends StatefulWidget {
  const _ListTab({required this.costs, required this.summary, required this.seasonName, required this.isAdmin, required this.members, required this.summaryRowController});

  final List<CostEntity> costs;
  final CostSummaryEntity summary;
  final String seasonName;
  final bool isAdmin;
  final List<CostMemberEntity> members;
  final ScrollController summaryRowController;

  @override
  State<_ListTab> createState() => _ListTabState();
}

class _ListTabState extends State<_ListTab> {
  CostViewMode _mode = CostViewMode.byMember;
  CostDateFilter _dateFilter = CostDateFilter.allTime;
  DateTime _selectedDate = DateTime.now();
  DateTimeRange? _selectedRange;
  CostMemberEntity? _selectedMember;
  final GlobalKey _measureKey = GlobalKey();
  double _filterHeight = 84;
  bool _measureQueued = false;

  void _measureFilterBar() {
    if (_measureQueued) return;
    _measureQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureQueued = false;
      if (!mounted) return;
      final box = _measureKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final height = box.size.height + Dimensions.paddingSizeDefault * 2;
      if ((height - _filterHeight).abs() > 0.5) setState(() => _filterHeight = height);
    });
  }

  /// The server-side filter matching what the filter bar shows: the member /
  /// mine selection narrowed further by the date scope. Any change reloads
  /// the list from the server, so the list and its summary always describe
  /// the same entries.
  CostFilter get _filter => CostFilter(
    memberId: _mode == CostViewMode.byMember ? _selectedMember?.id : null,
    mine: _mode == CostViewMode.mine,
    date: _dateFilter == CostDateFilter.day ? _selectedDate : null,
    start: _dateFilter == CostDateFilter.range ? _selectedRange?.start : null,
    end: _dateFilter == CostDateFilter.range ? _selectedRange?.end : null,
  );

  void _applyFilter(VoidCallback change) {
    setState(change);
    context.read<CostBloc>().add(CostEvent.filterChanged(_filter));
  }

  List<_Stat> _summary(BuildContext context) {
    final c = context.customThemeColors;
    final summary = widget.summary;
    return [
      _Stat(context.local.totalCost, CostFormatters.taka(summary.total), Icons.shopping_cart_rounded, c.primaryColor),
      _Stat(context.local.entries, '${summary.entries}', Icons.receipt_long_rounded, c.infoColor),
      _Stat(context.local.products, '${summary.items}', Icons.inventory_2_rounded, c.secondaryColor),
      _Stat(context.local.avgPerEntry, CostFormatters.taka(summary.average), Icons.trending_up_rounded, c.successColor),
    ];
  }

  void _onEdit(BuildContext context, CostEntity cost) {
    final bloc = context.read<CostBloc>();
    showCostEditSheet(
      context: context,
      members: widget.members,
      existing: cost,
      onSubmit: ({required personId, required date, required items}) => bloc.add(CostEvent.update(id: cost.id, personId: personId, date: date, items: items)),
    );
  }

  Future<void> _onDelete(BuildContext context, CostEntity cost) async {
    final bloc = context.read<CostBloc>();
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.local.deleteCost,
      message: context.local.deleteCostConfirm(cost.personName, CostFormatters.taka(cost.total), cost.itemCount),
      confirmLabel: context.local.delete,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (confirmed) {
      bloc.add(CostEvent.delete(cost.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.costs;
    final members = widget.members;
    final showFooter = ResponsiveHelper.isDesktop(context);
    _measureFilterBar();

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = (constraints.maxWidth < Dimensions.webMaxWidth ? constraints.maxWidth : Dimensions.webMaxWidth) - PageLayout.sidePadding(context) * 2;

        return RefreshIndicator(
          onRefresh: () async {
            context.read<CostBloc>().add(const CostEvent.refresh());
            await Future<void>.delayed(const Duration(milliseconds: 600));
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Align(alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), Dimensions.paddingSizeLarge, PageLayout.sidePadding(context), 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (widget.seasonName.isNotEmpty) SectionTitle(title: context.local.seasonName(widget.seasonName), icon: Icons.event_note_rounded, trailing: StatRowScrollArrows(controller: widget.summaryRowController, strideBuilder: (viewport) => StatCardSlider.strideFor(context, viewport, maxCardWidth: 200))),
                                _SummaryGrid(stats: _summary(context), controller: widget.summaryRowController, overlayArrows: widget.seasonName.isEmpty),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _CostFilterHeader(
                        height: _filterHeight,
                        mode: _mode,
                        members: members,
                        selectedMember: _selectedMember,
                        dateFilter: _dateFilter,
                        selectedDate: _selectedDate,
                        selectedRange: _selectedRange,
                        onModeChanged: (m) => _applyFilter(() => _mode = m),
                        onMemberChanged: (m) => _applyFilter(() {
                          _selectedMember = m;
                          _mode = CostViewMode.byMember;
                        }),
                        onDateFilterChanged: (d) => _applyFilter(() => _dateFilter = d),
                        onDateChanged: (d) => _applyFilter(() {
                          _selectedDate = d;
                          _dateFilter = CostDateFilter.day;
                        }),
                        onRangeChanged: (r) => _applyFilter(() {
                          _selectedRange = r;
                          _dateFilter = CostDateFilter.range;
                        }),
                      ),
                    ),
                    // Lazy rows: only the visible tiles are built (and animated).
                    SliverLayoutBuilder(
                      builder: (context, sliverConstraints) {
                        final side = math.max(0.0, (sliverConstraints.crossAxisExtent - Dimensions.webMaxWidth) / 2) + PageLayout.sidePadding(context);
                        return SliverMainAxisGroup(
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(side, Dimensions.paddingSizeSmall, side, Dimensions.paddingSizeDefault + context.bottomPadding),
                              sliver: filtered.isEmpty
                                  ? const SliverToBoxAdapter(child: _EmptyView())
                                  : SliverList.builder(
                                      itemCount: filtered.length,
                                      itemBuilder: (context, i) => Padding(
                                        padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
                                        child: AnimatedEntrance(
                                          delay: Duration(milliseconds: 30 * i),
                                          child: CostTile(cost: filtered[i], index: i, maskCost: false, showActions: widget.isAdmin, onEdit: () => _onEdit(context, filtered[i]), onDelete: () => _onDelete(context, filtered[i])),
                                        ),
                                      ),
                                    ),
                            ),
                            // Short list: the footer sits at the viewport bottom; long list: it follows the rows.
                            if (showFooter) const SliverFillRemaining(hasScrollBody: false, child: Align(alignment: Alignment.bottomCenter, child: AppFooter())),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                child: Offstage(
                  child: SizedBox(
                    width: contentWidth,
                    child: KeyedSubtree(
                      key: _measureKey,
                      child: CostFilterBar(
                        mode: _mode,
                        members: members,
                        selectedMember: _selectedMember,
                        dateFilter: _dateFilter,
                        selectedDate: _selectedDate,
                        selectedRange: _selectedRange,
                        onModeChanged: (_) {},
                        onMemberChanged: (_) {},
                        onDateFilterChanged: (_) {},
                        onDateChanged: (_) {},
                        onRangeChanged: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Pinned filter header: the filter controls stay at the top while the list
/// scrolls. Its height follows the measured wrap so the chips keep the same
/// layout they had in the page flow.
class _CostFilterHeader extends SliverPersistentHeaderDelegate {
  _CostFilterHeader({
    required this.height,
    required this.mode,
    required this.members,
    required this.selectedMember,
    required this.dateFilter,
    required this.selectedDate,
    required this.selectedRange,
    required this.onModeChanged,
    required this.onMemberChanged,
    required this.onDateFilterChanged,
    required this.onDateChanged,
    required this.onRangeChanged,
  });

  final double height;
  final CostViewMode mode;
  final List<CostMemberEntity> members;
  final CostMemberEntity? selectedMember;
  final CostDateFilter dateFilter;
  final DateTime selectedDate;
  final DateTimeRange? selectedRange;
  final ValueChanged<CostViewMode> onModeChanged;
  final ValueChanged<CostMemberEntity?> onMemberChanged;
  final ValueChanged<CostDateFilter> onDateFilterChanged;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<DateTimeRange> onRangeChanged;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final pinned = overlapsContent || shrinkOffset > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: pinned ? context.theme.scaffoldBackgroundColor : context.theme.scaffoldBackgroundColor.withValues(alpha: 0),
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Align(alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: PageLayout.sidePadding(context), vertical: Dimensions.paddingSizeDefault),
                  child: CostFilterBar(
                    mode: mode,
                    members: members,
                    selectedMember: selectedMember,
                    dateFilter: dateFilter,
                    selectedDate: selectedDate,
                    selectedRange: selectedRange,
                    onModeChanged: onModeChanged,
                    onMemberChanged: onMemberChanged,
                    onDateFilterChanged: onDateFilterChanged,
                    onDateChanged: onDateChanged,
                    onRangeChanged: onRangeChanged,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _CostFilterHeader oldDelegate) => true;
}

// ─────────────────────────────────────────────────────────────────────────
// Entry tab
// ─────────────────────────────────────────────────────────────────────────

class _EntryTab extends StatelessWidget {
  const _EntryTab({required this.members});
  final List<CostMemberEntity> members;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CostBloc>();
    return _CostTabScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(title: context.local.newCost, icon: Icons.add_shopping_cart_rounded),
          CostEntryForm(
            key: const ValueKey('cost-entry-form'),
            members: members,
            onSubmit: ({required personId, required date, required items}) => bloc.add(CostEvent.add(personId: personId, date: date, items: items)),
          ),
          SizedBox(height: context.bottomPadding),
        ],
      ),
    );
  }
}

/// Opens the edit form — a dialog on desktop / tablet, a bottom sheet on phone.
Future<void> showCostEditSheet({
  required BuildContext context,
  required List<CostMemberEntity> members,
  required CostEntity existing,
  required void Function({required String personId, required DateTime date, required List<CostItemEntity> items}) onSubmit,
}) {
  return context.showAdaptiveSheet<void>(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.local.editCost,
          style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: context.customThemeColors.textPrimaryColor),
        ),
        const SizedBox(height: Dimensions.paddingSizeLarge),
        CostEntryForm(
          members: members,
          existing: existing,
          onSubmit: ({required personId, required date, required items}) {
            onSubmit(personId: personId, date: date, items: items);
            Navigator.of(context).pop();
          },
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────
// Shared
// ─────────────────────────────────────────────────────────────────────────

class _CostTabScroll extends StatelessWidget {
  const _CostTabScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, viewportConstraints) {
        final showFooter = ResponsiveHelper.isDesktop(context);
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: showFooter ? viewportConstraints.maxHeight : viewportConstraints.maxHeight),
                child: Align(alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
                    child: Padding(padding: EdgeInsets.symmetric(horizontal: PageLayout.sidePadding(context), vertical: Dimensions.paddingSizeLarge), child: child),
                  ),
                ),
              ),
              if (showFooter) const AppFooter(),
            ],
          ),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final canManage = context.read<RoleCubit>().state.canManage;
    return AppErrorState(error: message, onRetry: () => context.read<CostBloc>().add(CostEvent.started(isAdmin: canManage)));
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(title: context.local.noCostEntries, icon: Icons.shopping_cart_outlined);
  }
}

/// Width-adaptive summary metric grid (reuses the dashboard's [StatCard]).
class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.stats, required this.controller, required this.overlayArrows});
  final List<_Stat> stats;
  final ScrollController controller;

  /// False when the season header already hosts the row's arrows.
  final bool overlayArrows;

  @override
  Widget build(BuildContext context) {
    return StatCardSlider(
      maxCardWidth: 200,
      regularExtent: 168,
      controller: controller,
      overlayArrows: overlayArrows,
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
