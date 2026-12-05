import 'package:mess_pilot/core/widgets/refresh_on_request.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/features/home/presentation/widgets/home_dashboard_shimmer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/core/widgets/stat_card.dart';
import 'package:mess_pilot/core/widgets/stat_card_slider.dart';
import 'package:mess_pilot/core/widgets/mess_google_map_sheet.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/home/domain/entities/dashboard_entity.dart';
import 'package:mess_pilot/features/home/presentation/bloc/home_bloc.dart';
import 'package:mess_pilot/features/home/presentation/bloc/home_event.dart';
import 'package:mess_pilot/features/home/presentation/bloc/home_state.dart';
import 'package:mess_pilot/features/home/presentation/widgets/animated_entrance.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_formatters.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_hero_banner.dart';
import 'package:mess_pilot/features/home/presentation/widgets/feedback_banner_card.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_top_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/home_sliver_app_bar.dart';
import 'package:mess_pilot/features/membership/data/membership_api_service.dart';
import 'package:mess_pilot/features/membership/presentation/bloc/membership_cubit.dart';
import 'package:mess_pilot/features/home/presentation/widgets/member_stats_table.dart';
import 'package:mess_pilot/features/home/presentation/widgets/pinned_notice_card.dart';
import 'package:mess_pilot/features/home/presentation/widgets/pinned_section_header.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_title.dart';
import 'package:mess_pilot/features/home/presentation/widgets/stat_panel.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/features/membership/presentation/screens/membership_gate.dart';

/// Builds the shared mess/personal metric lists from a [DashboardEntity].
List<StatPanelItem> _messStats(BuildContext context, DashboardEntity d) {
  final c = context.customThemeColors;
  return [
    StatPanelItem(context.local.uiTotalBalance, DashboardFormatters.taka(d.totalBalance), Icons.account_balance_wallet_rounded, c.primaryColor),
    StatPanelItem(context.local.uiMealBalance, DashboardFormatters.taka(d.mealBalance), Icons.restaurant_rounded, c.secondaryColor),
    StatPanelItem(context.local.fundBalance, DashboardFormatters.taka(d.fundBalance), Icons.savings_rounded, c.infoColor),
    StatPanelItem(context.local.uiTotalDeposit, DashboardFormatters.taka(d.totalDeposit), Icons.payments_rounded, c.successColor),
    StatPanelItem(context.local.uiCostCost, DashboardFormatters.taka(d.bazerCost), Icons.shopping_cart_rounded, c.warningColor),
    StatPanelItem(context.local.uiTotalMeal, DashboardFormatters.number(d.totalMeal), Icons.set_meal_rounded, c.infoColor),
    StatPanelItem(context.local.mealRate, DashboardFormatters.taka(d.mealRate), Icons.sell_rounded, c.secondaryColor),
  ];
}

List<StatPanelItem> _myStats(BuildContext context, DashboardEntity d) {
  final c = context.customThemeColors;
  return [
    StatPanelItem(context.local.uiMyTotalMeal, DashboardFormatters.number(d.myTotalMeal), Icons.restaurant_menu_rounded, c.primaryColor),
    StatPanelItem(context.local.uiMyDeposit, DashboardFormatters.taka(d.myDeposit), Icons.account_balance_wallet_rounded, c.successColor),
    StatPanelItem(context.local.uiMyRemaining, DashboardFormatters.taka(d.myRemaining), Icons.account_balance_rounded, d.myRemaining < 0 ? c.errorColor : c.successColor),
  ];
}

/// Responsive home dashboard.
///
/// Switches between three professionally-tuned layouts:
/// * **Phone** — collapsing hero [SliverAppBar] + single column.
/// * **Tablet** — compact top bar + gradient banner + two-column body.
/// * **Desktop** — full top navigation bar + gradient banner + multi-column.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final showDesktopBar = ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context);
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: showDesktopBar ? PreferredSize(
        preferredSize: const Size.fromHeight(DashboardTopBar.height),
        child: Builder(builder: (context) => DashboardTopBar(active: DashboardSection.home, onProfileTap: () => Scaffold.of(context).openEndDrawer())),
      ) : null,
      endDrawer: ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context) ? const WebProfileDrawer() : null,
      body: MembershipGate(loadingChild: const HomeDashboardShimmer(), connectedChild: BlocProvider<HomeBloc>(create: (_) => getIt<HomeBloc>()..add(const HomeEvent.loadDashboard()), child: RefreshOnRequest(route: AppRoutes.home, onRefresh: (context) => context.read<HomeBloc>().add(const HomeEvent.refreshDashboard()), child: const _HomeView()))),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          return state.when(
            initial: _loading,
            loading: _loading,
            error: (message) => _ErrorView(message: message),
            loaded: (dashboard) {
              final user = context.watch<AuthBloc>().state.maybeWhen(authenticated: (user) => user, orElse: () => null);
              final role = context.watch<RoleCubit>().state;
              final scoped = dashboard.copyWith(userName: user?.name, isManager: role.canManage);

              if (ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context)) {
                return _DesktopDashboard(dashboard: scoped);
              }
              // Phone + small tablet → animated bottom nav bar (capped width).
              return _PhoneDashboard(dashboard: scoped);
            },
          );
        },
    );
  }

  Widget _loading() => const HomeDashboardShimmer();
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppErrorState(error: message, onRetry: () => context.read<HomeBloc>().add(const HomeEvent.loadDashboard()));
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Phone — collapsing hero + single column (sliver layout).
// ─────────────────────────────────────────────────────────────────────────

class _PhoneDashboard extends StatefulWidget {
  const _PhoneDashboard({required this.dashboard});
  final DashboardEntity dashboard;

  @override
  State<_PhoneDashboard> createState() => _PhoneDashboardState();
}

class _PhoneDashboardState extends State<_PhoneDashboard> {
  final _scrollController = ScrollController();
  final _messRowController = ScrollController();

  /// Created once so repeated dashboard rebuilds reuse the same widget
  /// instance and the pinned header skips redundant rebuilds.
  late final _messArrows = StatRowScrollArrows(controller: _messRowController, strideBuilder: (viewport) => StatCardSlider.strideFor(context, viewport));

  // Zero-height anchors used to scroll to a section from the bottom nav.
  final _statsAnchor = GlobalKey();
  final _noticeAnchor = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    _messRowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = widget.dashboard;
    final photoUrl = context.select<AuthBloc, String?>((bloc) => bloc.state.maybeWhen(authenticated: (user) => user.photoUrl, orElse: () => null));
    final showMembers = dashboard.isManager || dashboard.members.isNotEmpty;
    final membershipState = context.watch<MembershipCubit>().state;
    final membership = membershipState is MembershipLoaded ? membershipState.status.current : null;
    final canSwitchMembership = membership != null && membershipState is MembershipLoaded && membershipState.status.memberships.any((item) => item.messId == membership.messId && item.canSwitch && !item.isCurrent);

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                HomeSliverAppBar(
                  userName: dashboard.userName,
                  photoUrl: photoUrl,
                  currentSeasonName: dashboard.currentSeasonName,
                  expandedHeight: 170,
                  showStats: dashboard.isMember,
                  myTotalMeal: dashboard.myTotalMeal,
                  myDeposit: dashboard.myDeposit,
                  myRemaining: dashboard.myRemaining,
                  membership: membership,
                  hasSwitch: canSwitchMembership,
                ),
                if (dashboard.isManager) ...[
                  ..._buildMessSection(context, dashboard),
                  ..._buildCardSection(dashboard),
                  SliverToBoxAdapter(child: SizedBox(key: _statsAnchor, height: 0)),
                  ..._buildMySection(context, dashboard),
                  if (showMembers) ..._buildMembersSection(context, dashboard),
                ] else ...[
                  ..._buildMySection(context, dashboard),
                  SliverToBoxAdapter(child: SizedBox(key: _statsAnchor, height: 0)),
                  ..._buildCardSection(dashboard),
                  ..._buildMessSection(context, dashboard),
                  if (showMembers) ..._buildMembersSection(context, dashboard),
                ],
                SliverToBoxAdapter(child: SizedBox(key: _noticeAnchor, height: 0)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge, Dimensions.paddingSizeExtraLarge32),
                  sliver: SliverToBoxAdapter(
                    child: AnimatedEntrance(child: PinnedNoticeCard(notice: dashboard.pinnedNotice)),
                  ),
                ),
              ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildMessSection(BuildContext context, DashboardEntity dashboard) {
    final stats = _messStats(context, dashboard);
    return [
      SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: PinnedSectionHeader(title: context.local.uiMessSection, icon: Icons.groups_rounded, trailing: _messArrows),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
            sliver: SliverToBoxAdapter(
              child: StatCardSlider(
                itemCount: stats.length,
                itemBuilder: (context, index) => AnimatedEntrance(
                  delay: Duration(milliseconds: 50 * index),
                  child: _statCard(stats[index]),
                ),
                controller: _messRowController,
                clipBehavior: Clip.none,
                overlayArrows: false,
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
              ),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildCardSection(DashboardEntity dashboard) {
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
        sliver: SliverToBoxAdapter(child: AnimatedEntrance(child: _MessDetailsCard(dashboard: dashboard))),
      ),
      const SliverPadding(
        padding: EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, 0, Dimensions.paddingSizeLarge, Dimensions.paddingSizeDefault),
        sliver: SliverToBoxAdapter(child: AnimatedEntrance(child: FeedbackBannerCard())),
      ),
    ];
  }

  /// A member's own numbers are already in the app bar, so the body only
  /// explains why they are missing for a user without a season membership.
  List<Widget> _buildMySection(BuildContext context, DashboardEntity dashboard) {
    if (dashboard.isMember) return const [];
    return [
      SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: PinnedSectionHeader(title: context.local.uiMySection, icon: Icons.person_rounded),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
            sliver: SliverToBoxAdapter(child: _NoSeasonMembershipCard(message: context.local.noSeasonMembershipAccess)),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildMembersSection(BuildContext context, DashboardEntity dashboard) {
    return [
      SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: PinnedSectionHeader(title: context.local.members, icon: Icons.bar_chart_rounded),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
            sliver: SliverToBoxAdapter(
              child: MemberStatsTable(members: dashboard.members, mealRate: dashboard.mealRate),
            ),
          ),
        ],
      ),
    ];
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Big tablet + desktop — full top navigation bar + gradient banner + columns.
// ─────────────────────────────────────────────────────────────────────────

class _DesktopDashboard extends StatefulWidget {
  const _DesktopDashboard({required this.dashboard});
  final DashboardEntity dashboard;

  @override
  State<_DesktopDashboard> createState() => _DesktopDashboardState();
}

class _DesktopDashboardState extends State<_DesktopDashboard> {
  /// Content width from which the overview and detail rows use two columns.
  static const double _wideBreakpoint = 1000;

  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Widget _mySection(BuildContext context, DashboardEntity dashboard, double width) {
    final items = _myStats(context, dashboard);
    return dashboard.isMember
      ? StatPanel(title: context.local.uiMySection, icon: Icons.person_rounded, items: items, columns: StatPanel.columnsFor(width, items.length))
      : _NoSeasonMembershipCard(message: context.local.noSeasonMembershipAccess);
  }

  Widget _messSection(BuildContext context, DashboardEntity dashboard, double width) {
    final items = _messStats(context, dashboard);
    return StatPanel(title: context.local.uiMessSection, icon: Icons.groups_rounded, items: items, columns: StatPanel.columnsFor(width, items.length));
  }

  Widget _membersSection(BuildContext context, DashboardEntity dashboard) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(title: context.local.members, icon: Icons.bar_chart_rounded),
      MemberStatsTable(members: dashboard.members, mealRate: dashboard.mealRate),
    ],
  );

  Widget _infoColumn(BuildContext context, DashboardEntity dashboard) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(title: context.local.mess, icon: Icons.home_work_outlined),
      AnimatedEntrance(child: _MessDetailsCard(dashboard: dashboard)),
      const SizedBox(height: Dimensions.paddingSizeDefault),
      const AnimatedEntrance(child: FeedbackBannerCard()),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final dashboard = widget.dashboard;
    const gap = Dimensions.paddingSizeExtraLarge24;
    final showMembers = dashboard.isManager || dashboard.members.isNotEmpty;
    // Managers lead with the mess overview; members lead with their own numbers.
    return Scrollbar(
      controller: _scrollController,
      child: AppPageScrollView(
        controller: _scrollController,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
            child: Padding(
              padding: const EdgeInsets.all(gap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Welcome + balance beside the pinned notice.
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: AnimatedEntrance(child: _heroBanner(dashboard))),
                        const SizedBox(width: Dimensions.paddingSizeLarge),
                        Expanded(flex: 2, child: AnimatedEntrance(child: PinnedNoticeCard(notice: dashboard.pinnedNotice))),
                      ],
                    ),
                  ),
                  const SizedBox(height: gap),
                  // Two columns on wide screens, one column on narrower big tablets.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= _wideBreakpoint;
                      // Panel widths follow the column flex (3 : 2) so each picks its own cell count.
                      final columnsWidth = constraints.maxWidth - Dimensions.paddingSizeLarge;
                      final mess = (flex: 3, child: _messSection(context, dashboard, wide ? columnsWidth * 3 / 5 : constraints.maxWidth));
                      final mine = (flex: 2, child: _mySection(context, dashboard, wide ? columnsWidth * 2 / 5 : constraints.maxWidth));
                      final overview = dashboard.isManager ? [mess, mine] : [mine, mess];
                      final members = showMembers ? _membersSection(context, dashboard) : null;
                      final info = _infoColumn(context, dashboard);
                      if (!wide) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final item in overview) ...[item.child, const SizedBox(height: gap)],
                            ?members,
                            if (members != null) const SizedBox(height: gap),
                            info,
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Not an IntrinsicHeight: its height estimate of the panels ran a couple of pixels short.
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < overview.length; i++) ...[
                                if (i > 0) const SizedBox(width: Dimensions.paddingSizeLarge),
                                Expanded(flex: overview[i].flex, child: overview[i].child),
                              ],
                            ],
                          ),
                          const SizedBox(height: gap),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (members != null) ...[
                                Expanded(flex: 3, child: members),
                                const SizedBox(width: Dimensions.paddingSizeLarge),
                              ],
                              Expanded(flex: 2, child: info),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: Dimensions.paddingSizeExtraLarge32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Shared helpers.
// ─────────────────────────────────────────────────────────────────────────

class _NoSeasonMembershipCard extends StatelessWidget {
  const _NoSeasonMembershipCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: colors.infoColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        border: Border.all(color: colors.infoColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: colors.infoColor),
          const SizedBox(width: Dimensions.paddingSizeDefault),
          Expanded(child: Text(message, style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor, height: 1.4))),
        ],
      ),
    );
  }
}

class _MessDetailsCard extends StatefulWidget {
  const _MessDetailsCard({required this.dashboard});

  final DashboardEntity dashboard;

  @override
  State<_MessDetailsCard> createState() => _MessDetailsCardState();
}

class _MessDetailsCardState extends State<_MessDetailsCard> {
  bool _openingMap = false;

  Future<void> _openMap() async {
    if (_openingMap) return;
    setState(() => _openingMap = true);
    try {
      final mess = await MembershipApiService(getIt<ApiClient>()).getMessDetails();
      if (!mounted) return;
      if (mess.latitude == null || mess.longitude == null) {
        context.showInfoSnackBar(context.local.messLocationNotSet);
        return;
      }
      setState(() => _openingMap = false);
      await showMessGoogleMap(context: context, latitude: mess.latitude, longitude: mess.longitude, address: mess.address);
    } catch (error) {
      if (mounted) context.showErrorSnackBar(error);
    } finally {
      if (mounted && _openingMap) setState(() => _openingMap = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final dashboard = widget.dashboard;
    const compactButtonStyle = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, Dimensions.buttonHeightSmall)), visualDensity: VisualDensity.standard);

    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: colors.cardBackgroundColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
        border: Border.all(color: colors.borderColor.withValues(alpha: 0.6)),
      ),
      child: Builder(
        builder: (context) {
          final contacts = [
            if ([dashboard.managerName, dashboard.managerEmail, dashboard.managerPhone].any((value) => value.isNotEmpty))
              _MessContact(title: context.local.roleManager, name: dashboard.managerName, email: dashboard.managerEmail, phone: dashboard.managerPhone),
            if ([dashboard.actingManagerName, dashboard.actingManagerEmail, dashboard.actingManagerPhone].any((value) => value.isNotEmpty))
              _MessContact(title: context.local.roleActingManager, name: dashboard.actingManagerName, email: dashboard.actingManagerEmail, phone: dashboard.actingManagerPhone),
          ];
          // Small phones stack the contacts; every other size shares the row equally.
          final stacked = ResponsiveHelper.isSmallMobile(context);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stacked)
                for (var index = 0; index < contacts.length; index++) ...[
                  if (index > 0) const SizedBox(height: Dimensions.paddingSizeLarge),
                  contacts[index],
                ]
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var index = 0; index < contacts.length; index++) ...[
                      if (index > 0) const SizedBox(width: Dimensions.paddingSizeLarge),
                      Expanded(child: contacts[index]),
                    ],
                  ],
                ),
              if (dashboard.messAddress.isNotEmpty) ...[
                const SizedBox(height: Dimensions.paddingSizeLarge),
                Container(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  decoration: BoxDecoration(color: colors.primaryColor.withValues(alpha: context.isDarkMode ? 0.14 : 0.07), borderRadius: BorderRadius.circular(Dimensions.radiusLarge)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on_rounded, color: colors.primaryColor),
                      const SizedBox(width: Dimensions.paddingSizeSmall),
                      Expanded(child: Text(dashboard.messAddress, maxLines: 3, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(color: colors.textPrimaryColor))),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: Dimensions.paddingSizeLarge),
              Wrap(
                spacing: Dimensions.paddingSizeSmall,
                runSpacing: Dimensions.paddingSizeSmall,
                children: [
                  FilledButton.icon(
                    style: compactButtonStyle,
                    onPressed: _openingMap ? null : _openMap,
                    icon: _openingMap ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.map_outlined),
                    label: Text(context.local.showOnMap),
                  ),
                  OutlinedButton.icon(style: compactButtonStyle, onPressed: () => context.go(AppRoutes.opinions), icon: const Icon(Icons.forum_outlined), label: Text(context.local.shareOpinion)),
                  OutlinedButton.icon(style: compactButtonStyle, onPressed: () => context.go(AppRoutes.polls), icon: const Icon(Icons.poll_outlined), label: Text(context.local.pollPolls)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MessContact extends StatelessWidget {
  const _MessContact({required this.title, required this.name, required this.email, required this.phone});

  final String title;
  final String name;
  final String email;
  final String phone;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.primaryColor)),
        if (name.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimaryColor)),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        ],
        if (email.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          _MessContactLine(icon: Icons.email_outlined, value: email),
        ],
        if (phone.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          _MessContactLine(icon: Icons.phone_outlined, value: phone),
        ],
      ],
    );
  }
}

class _MessContactLine extends StatelessWidget {
  const _MessContactLine({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: Dimensions.iconSizeSmall, color: colors.textSecondaryColor)),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Flexible(child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor))),
      ],
    );
  }
}

Widget _statCard(StatPanelItem stat) => StatCard(label: stat.label, value: stat.value, icon: stat.icon, accent: stat.accent);

Widget _heroBanner(DashboardEntity d) => DashboardHeroBanner(userName: d.userName, totalBalance: d.totalBalance, seasonName: d.currentSeasonName);

Future<void> _refresh(BuildContext context) async {
  context.read<HomeBloc>().add(const HomeEvent.refreshDashboard());
  await Future<void>.delayed(const Duration(milliseconds: 900));
}
