import 'package:mess_pilot/core/notifications/section_refresh.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/errors/failures.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/core/widgets/app_dialog.dart';
import 'package:mess_pilot/core/widgets/home_back_button.dart';
import 'package:mess_pilot/core/widgets/segmented_tab_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/main_page_body.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/membership/presentation/bloc/membership_cubit.dart';
import 'package:mess_pilot/features/season/domain/entities/auto_create_season_entity.dart';
import 'package:mess_pilot/features/season/domain/entities/season_entity.dart';
import 'package:mess_pilot/features/season/domain/entities/season_overview_entity.dart';
import 'package:mess_pilot/features/season/presentation/bloc/season_bloc.dart';
import 'package:mess_pilot/features/season/presentation/bloc/season_event.dart';
import 'package:mess_pilot/features/season/presentation/bloc/season_state.dart';
import 'package:mess_pilot/features/season/presentation/widgets/auto_create_season_card.dart';
import 'package:mess_pilot/features/season/presentation/widgets/current_season_card.dart';
import 'package:mess_pilot/features/season/presentation/widgets/season_form_sheet.dart';
import 'package:mess_pilot/features/season/presentation/widgets/season_tile.dart';

/// Season management (manager / acting manager).
///
/// A mess can run many seasons at once; the manager works in the one "in
/// use". They can create (copying a season's members who haven't left),
/// edit, end, disable / enable, delete and switch seasons. Creating a season
/// doesn't end another; ending one stops new data after its end date. When
/// the season in use changes the app goes home so every screen reloads that
/// season's data. With auto-create on, the backend creates a new season on
/// the chosen day of each month and switches the members to it.
///
/// Every action shows progress (the list stays visible and actions are
/// disabled meanwhile) and ends with a success or the backend's specific error.
class SeasonManagementScreen extends StatelessWidget {
  const SeasonManagementScreen({this.showCreateTab = false, super.key});

  final bool showCreateTab;

  @override
  Widget build(BuildContext context) {
    final canManage = context.read<RoleCubit>().state.canManage;
    return BlocProvider<SeasonBloc>(
      create: (_) {
        final bloc = getIt<SeasonBloc>();
        if (canManage) bloc.add(const SeasonEvent.started());
        return bloc;
      },
      child: _SeasonView(showCreateTab: showCreateTab),
    );
  }
}

class _SeasonView extends StatelessWidget {
  const _SeasonView({required this.showCreateTab});

  final bool showCreateTab;

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<RoleCubit>().state.canManage;
    final showWebAppBar = MainPageBody.showWebAppBar(context);

    final content = BlocBuilder<SeasonBloc, SeasonState>(
      builder: (context, state) => state.maybeWhen(
        error: (message) => _ErrorView(message: message),
        loaded: (overview, busy) => _SeasonBody(overview: overview, busy: busy, showCreateTab: showCreateTab),
        orElse: () => const Center(child: AppLoader()),
      ),
    );

    // Load when the authenticated user gains manager access.
    return BlocListener<RoleCubit, UserRole>(
      listenWhen: (prev, curr) => prev != curr && curr.canManage,
      listener: (context, _) => context.read<SeasonBloc>().add(const SeasonEvent.started()),
      child: Scaffold(
        backgroundColor: context.theme.scaffoldBackgroundColor,
        endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
        appBar: showWebAppBar ? null : AppBar(leading: const HomeBackButton(), title: Text(context.local.seasonManagement)),
        body: MainPageBody(
          title: context.local.seasonManagement,
          child: canManage ? content : const _ManagerOnlyView(),
        ),
      ),
    );
  }
}

enum _SeasonTab { seasons, create }

class _SeasonBody extends StatefulWidget {
  const _SeasonBody({required this.overview, required this.busy, required this.showCreateTab});

  final SeasonOverviewEntity overview;
  final bool busy;
  final bool showCreateTab;

  @override
  State<_SeasonBody> createState() => _SeasonBodyState();
}

class _SeasonBodyState extends State<_SeasonBody> {
  late _SeasonTab _tab;

  SeasonOverviewEntity get overview => widget.overview;
  bool get busy => widget.busy;

  @override
  void initState() {
    super.initState();
    _tab = widget.showCreateTab ? _SeasonTab.create : _SeasonTab.seasons;
  }

  @override
  void didUpdateWidget(covariant _SeasonBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showCreateTab != widget.showCreateTab) _tab = widget.showCreateTab ? _SeasonTab.create : _SeasonTab.seasons;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), Dimensions.paddingSizeLarge, PageLayout.sidePadding(context), Dimensions.paddingSizeExtraLarge),
                  child: SegmentedTabBar<_SeasonTab>(
                    tabs: [PillTab(value: _SeasonTab.seasons, label: context.local.allSeasons), PillTab(value: _SeasonTab.create, label: context.local.newSeason)],
                    selected: _tab,
                    onChanged: (tab) => context.go(tab == _SeasonTab.create ? AppRoutes.createSeason : AppRoutes.seasons),
                  ),
                ),
              ),
            ),
            Expanded(child: RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: AppPageScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            maxWidth: PageLayout.contentMaxWidth,
            padding: EdgeInsets.fromLTRB(PageLayout.sidePadding(context), 0, PageLayout.sidePadding(context), Dimensions.paddingSizeLarge),
            children: [
              if (_tab == _SeasonTab.create) ...[
                        AutoCreateSeasonCard(
                        setting: overview.autoCreate,
                        onToggle: busy ? null : (enabled) => _toggleAutoCreate(context, enabled),
                        onChangeDay: null,
                        onDayChanged: busy ? null : (day) => _setAutoCreateDay(context, day),
                        inlineDay: true,
                        ),
                        const SizedBox(height: Dimensions.paddingSizeExtraLarge24),
                        Container(
                          padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
                          decoration: BoxDecoration(color: context.customThemeColors.surfaceColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault), border: Border.all(color: context.customThemeColors.borderColor)),
                          child: SeasonForm(
                          inline: true,
                          enabled: !busy,
                          sources: overview.seasons,
                          defaultSourceId: overview.currentSeasonId,
                          onSubmit: (form) {
                            final done = Completer<Failure?>();
                            context.read<SeasonBloc>().add(SeasonEvent.create(name: form.name, startDate: form.startDate, sourceSeasonId: form.sourceSeasonId!, done: done));
                            return done.future;
                          },
                          onSaved: (name) {
                            context.showSuccessSnackBar(context.local.seasonCreated(name));
                            context.go(AppRoutes.seasons);
                            // Copied members, the manager among them, now work in the new season.
                            _reloadApp(context);
                          },
                          ),
                        ),
                      ],
              if (_tab == _SeasonTab.seasons) ...[
                      CurrentSeasonCard(season: overview.current),
                      const SizedBox(height: Dimensions.paddingSizeDefault),
                      if (overview.seasons.isEmpty)
                        AppEmptyState(title: context.local.noSeasons, icon: Icons.calendar_month_outlined)
                      else
                        for (final season in overview.seasons)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                            child: SeasonTile(
                              season: season,
                              inUse: season.id == overview.currentSeasonId,
                              enabled: !busy,
                              onSwitch: () => _switchTo(context, season),
                              onEdit: () => _edit(context, season),
                              onEnd: () => _end(context, season),
                              onToggleDisabled: () => _toggleDisabled(context, season),
                              onDelete: () => _delete(context, season),
                            ),
                          ),
                      ],
            ],
          ),
            )),
          ],
        ),
        if (busy) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
      ],
    );
  }

  /// Switches and, once saved, goes home so every screen loads the season.
  Future<void> _switchTo(BuildContext context, SeasonEntity season) async {
    final done = Completer<Failure?>();
    context.read<SeasonBloc>().add(SeasonEvent.switchTo(season.id, done: done));
    if (await _report(context, done.future, context.local.seasonSwitched(season.name)) && context.mounted) await _reloadApp(context);
  }

  Future<void> _edit(BuildContext context, SeasonEntity season) async {
    final bloc = context.read<SeasonBloc>();
    final name = await showSeasonFormSheet(
      context,
      existing: season,
      onSubmit: (form) {
        final done = Completer<Failure?>();
        bloc.add(SeasonEvent.update(id: season.id, name: form.name, startDate: form.startDate, endDate: form.endDate, done: done));
        return done.future;
      },
    );
    if (name != null && context.mounted) context.showSuccessSnackBar(context.local.seasonUpdated(name));
  }

  Future<void> _end(BuildContext context, SeasonEntity season) async {
    if (!await _confirm(context, title: context.local.endSeason, message: context.local.endSeasonConfirm(season.name), action: context.local.endSeason, tone: AppDialogTone.warning) || !context.mounted) return;
    final done = Completer<Failure?>();
    context.read<SeasonBloc>().add(SeasonEvent.end(season.id, done: done));
    await _report(context, done.future, context.local.seasonEnded(season.name));
  }

  Future<void> _toggleDisabled(BuildContext context, SeasonEntity season) async {
    final done = Completer<Failure?>();
    context.read<SeasonBloc>().add(SeasonEvent.setDisabled(id: season.id, disabled: !season.disabled, done: done));
    await _report(context, done.future, season.disabled ? context.local.seasonEnabled(season.name) : context.local.seasonDisabled(season.name));
  }

  /// Deletes [season] with all its data. If it was in use the backend moves
  /// the manager to another season, so the app reloads from home.
  Future<void> _delete(BuildContext context, SeasonEntity season) async {
    final confirmed = await _confirm(context, title: context.local.deleteSeason, message: context.local.deleteSeasonConfirm(season.name), action: context.local.delete, destructive: true);
    if (!confirmed || !context.mounted) return;
    final wasInUse = season.id == overview.currentSeasonId;
    final done = Completer<Failure?>();
    context.read<SeasonBloc>().add(SeasonEvent.delete(season.id, done: done));
    if (await _report(context, done.future, context.local.seasonDeleted(season.name)) && wasInUse && context.mounted) await _reloadApp(context);
  }

  Future<void> _toggleAutoCreate(BuildContext context, bool enabled) async {
    final done = Completer<Failure?>();
    context.read<SeasonBloc>().add(SeasonEvent.setAutoCreate(enabled: enabled, done: done));
    await _report(context, done.future, enabled ? context.local.autoCreateOn : context.local.autoCreateOff);
  }

  Future<void> _setAutoCreateDay(BuildContext context, int day) async {
    final bloc = context.read<SeasonBloc>();
    if (day == overview.autoCreate.day) return;
    final done = Completer<Failure?>();
    bloc.add(SeasonEvent.setAutoCreate(day: day, done: done));
    await _report(context, done.future, context.local.autoCreateDaySet(day == AutoCreateSeasonEntity.monthEnd ? context.local.monthEnd : context.local.dayOfMonth(day)));
  }

  Future<void> _refresh(BuildContext context) async {
    final done = Completer<Failure?>();
    context.read<SeasonBloc>().add(SeasonEvent.refresh(done: done));
    // Keeps the pull-to-refresh spinner until the reload actually finishes.
    final failure = await done.future;
    if (failure != null && context.mounted) context.showErrorSnackBar(failure);
  }

  /// Shows [success] or the failure's specific message once [outcome] lands;
  /// returns whether it succeeded.
  Future<bool> _report(BuildContext context, Future<Failure?> outcome, String success) async {
    final failure = await outcome;
    if (!context.mounted) return false;
    if (failure == null) {
      context.showSuccessSnackBar(success);
    } else {
      context.showErrorSnackBar(failure);
    }
    return failure == null;
  }

  /// The season in use changed: open home so every screen loads its data.
  Future<void> _reloadApp(BuildContext context) async {
    try {
      await context.read<AuthBloc>().refreshProfile();
      // The app bar's mess and season card reads this, not the profile.
      if (context.mounted) await context.read<MembershipCubit>().load();
      SectionRefresh.instance.requestAll();
      if (context.mounted) context.go(AppRoutes.home);
    } catch (error) {
      if (context.mounted) context.showErrorSnackBar(error);
    }
  }

  Future<bool> _confirm(BuildContext context, {required String title, required String message, required String action, bool destructive = false, AppDialogTone tone = AppDialogTone.primary}) async {
    return showAppConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: action,
      destructive: destructive,
      tone: tone,
      icon: destructive ? Icons.warning_amber_rounded : Icons.help_outline_rounded,
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AppErrorState(error: message, onRetry: () => context.read<SeasonBloc>().add(const SeasonEvent.started()));
  }
}

class _ManagerOnlyView extends StatelessWidget {
  const _ManagerOnlyView();

  @override
  Widget build(BuildContext context) {
    return AppStateView(title: context.local.stateAccessTitle, message: context.local.seasonManagementManagerOnly, icon: Icons.lock_outline_rounded);
  }
}
