import 'package:mess_pilot/core/widgets/app_dialog.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/core/widgets/app_user_avatar.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/core/widgets/code_picker_widget.dart';
import 'package:mess_pilot/core/widgets/home_back_button.dart';
import 'package:mess_pilot/core/widgets/segmented_tab_bar.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/membership/data/membership_api_service.dart';
import 'package:mess_pilot/features/membership/domain/entities/membership_status_entity.dart';
import 'package:mess_pilot/features/home/presentation/widgets/main_page_body.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/managed_member_tile.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/temporary_member_banner.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/mess_avatar.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/mess_formatters.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/mess_item_tile.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/my_membership_tile.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/season_picker_dialog.dart';
import 'package:mess_pilot/features/season/domain/entities/season_entity.dart';
import 'package:mess_pilot/features/season/domain/entities/season_overview_entity.dart';
import 'package:mess_pilot/features/season/domain/usecases/season_usecases.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ManageMembershipScreen extends StatefulWidget {
  const ManageMembershipScreen({super.key});

  @override
  State<ManageMembershipScreen> createState() => _ManageMembershipScreenState();
}

class _ManageMembershipScreenState extends State<ManageMembershipScreen> {
  final _emailController = TextEditingController();
  final _memberFocusNode = FocusNode();
  final _searchController = TextEditingController();

  /// What the screen last built from the two controllers. They also notify on
  /// caret / selection moves (e.g. tapping a field), which change nothing, so
  /// the screen only rebuilds when these change.
  String _builtSearch = '';
  bool _builtPhoneQuery = false;
  late final MembershipApiService _service;
  List<Map<String, dynamic>> _requests = [];
  List<Map<String, dynamic>> _invitations = [];
  List<Map<String, dynamic>> _members = [];
  /// Status filter per section (`all` when unset).
  final _statusFilters = <_ManagementSection, String>{};
  String _sort = 'newest';
  _ManagementSection _section = _ManagementSection.memberships;
  int? _selectedMembershipMessId;
  bool _loading = true;

  /// The user's own side: memberships, invitations received, requests sent.
  MembershipStatusEntity? _status;

  /// The user-side item whose action (switch, accept, …) is running, if any.
  String? _busyItem;
  bool _findingMember = false;
  Map<String, dynamic>? _selectedMember;
  String _dialCode = '+880';

  /// The member whose action (disable, promote, …) is running, if any.
  int? _busyMembershipId;

  /// The mess's seasons (manager only); new members join a running one.
  SeasonOverviewEntity? _seasons;

  /// The join request being approved / rejected, if any.
  int? _busyRequestId;

  /// The invitation being cancelled, if any.
  int? _busyInviteId;
  bool _sendingInvite = false;

  /// The mess side shows for the manager / acting manager of the current membership.
  /// Until the status arrives, the role from the signed-in profile decides, so
  /// the manager's tabs show right away instead of popping in after the load.
  bool get _canManage {
    final status = _status;
    return status == null ? context.read<RoleCubit>().state.canManage : const {'manager', 'acting_manager'}.contains(status.current?.role);
  }

  List<SeasonEntity> get _runningSeasons => [...?_seasons?.seasons.where((season) => season.status == SeasonStatus.running)];

  Map<int, List<MembershipSummaryEntity>> get _membershipsByMess {
    final groups = <int, List<MembershipSummaryEntity>>{};
    for (final membership in _status?.memberships ?? const <MembershipSummaryEntity>[]) {
      groups.putIfAbsent(membership.messId, () => []).add(membership);
    }
    return groups;
  }

  bool get _isPhoneQuery {
    final query = _emailController.text.trim();
    return query.isNotEmpty && RegExp(r'^\d+$').hasMatch(query);
  }

  @override
  void initState() {
    super.initState();
    _service = MembershipApiService(getIt<ApiClient>());
    _emailController.addListener(_refreshMemberField);
    _searchController.addListener(_refreshFilters);
    _load();
  }

  @override
  void dispose() {
    _emailController.removeListener(_refreshMemberField);
    _emailController.dispose();
    _memberFocusNode.dispose();
    _searchController.removeListener(_refreshFilters);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final status = await _service.getStatus();
      final manage = const {'manager', 'acting_manager'}.contains(status.current?.role);
      // Only the current mess's manager can read the mess side.
      final seasons = manage ? getIt<GetSeasonsUseCase>()(const NoParams()) : null;
      final admin = manage ? await Future.wait([_service.getManagerRequests(), _service.getManagerInvites(), _service.getManagerMembers(includeDisabled: true, includeLeft: true)]) : null;
      final seasonsResult = await seasons;
      if (mounted) {
        setState(() {
          _status = status;
          _requests = admin?[0] ?? [];
          _invitations = admin?[1] ?? [];
          _members = admin?[2] ?? [];
          _seasons = seasonsResult?.data ?? _seasons;
          if (_selectedMembershipMessId != null && !status.memberships.any((membership) => membership.messId == _selectedMembershipMessId)) _selectedMembershipMessId = null;
          if (!manage && _section.isMessSide) _section = _ManagementSection.memberships;
        });
        seasonsResult?.onFailure((failure) => context.showErrorSnackBar(failure.error));
      }
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Runs a user-side action keyed [key] (row spinner meanwhile) and reports
  /// [success]; on failure shows the backend's reason.
  Future<bool> _runUserAction(String key, Future<void> Function() action, String success, {bool refreshProfile = false}) async {
    setState(() => _busyItem = key);
    try {
      await action();
      if (refreshProfile && mounted) await context.read<AuthBloc>().refreshProfile();
      if (mounted) context.showSuccessSnackBar(success);
      return true;
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
      return false;
    } finally {
      if (mounted) setState(() => _busyItem = null);
    }
  }

  /// After the current membership changed every screen must show the new
  /// mess and season: match the role view to it and start again from home.
  void _openCurrentMembership() {
    context.go(AppRoutes.home);
  }

  Future<void> _switchTo(MembershipSummaryEntity membership) async {
    final switched = await _runUserAction('switch:${membership.messId}:${membership.seasonId}', () => _service.switchMembership(membership), context.local.switchedMembership(membership.messName, membership.seasonName), refreshProfile: true);
    if (switched && mounted) _openCurrentMembership();
  }

  Future<void> _acceptInvite(InviteSummaryEntity invite) async {
    // Joining makes the new membership current.
    final joined = await _runUserAction('invite:${invite.id}', () => _service.joinInvite(invite.inviteCode), context.local.joinedMess(invite.messName), refreshProfile: true);
    if (joined && mounted) _openCurrentMembership();
  }

  Future<void> _declineInvite(InviteSummaryEntity invite) async {
    if (await _runUserAction('invite:${invite.id}', () => _service.declineInvite(invite.inviteCode), context.local.inviteDeclined)) await _load();
  }

  Future<void> _cancelRequest(JoinRequestSummaryEntity request) async {
    if (await _runUserAction('request:${request.id}', () => _service.cancelJoinRequest(request.id), context.local.joinRequestCancelled)) await _load();
  }

  Future<void> _findMember() async {
    final value = _emailController.text.trim();
    final query = _isPhoneQuery ? '$_dialCode$value' : value;
    if (query.isEmpty) return;
    setState(() {
      _findingMember = true;
      _selectedMember = null;
    });
    try {
      final member = await _service.findMember(query);
      if (mounted) setState(() => _selectedMember = member);
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _findingMember = false);
    }
  }

  /// Asks which running season the found member joins, then invites them to it.
  Future<void> _invite() async {
    final member = _selectedMember;
    if (member == null || member['available'] != true) return;
    final local = context.local;
    final name = member['name'] as String? ?? local.member;
    final seasonId = await showSeasonPickerDialog(
      context,
      title: local.inviteMemberTitle(name),
      message: local.chooseSeasonToJoin(name),
      confirmLabel: local.invite,
      seasons: _runningSeasons,
      initialSeasonId: _seasons?.currentSeasonId,
      joinedSeasonIds: {for (final id in member['joined_season_ids'] as List<dynamic>? ?? const []) '$id'},
    );
    if (seasonId == null || !mounted) return;

    setState(() => _sendingInvite = true);
    final Map<String, dynamic> invite;
    try {
      invite = await _service.createInvite(member['id'] as String, seasonId: seasonId);
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
      return;
    } finally {
      if (mounted) setState(() => _sendingInvite = false);
    }
    if (!mounted) return;
    _emailController.clear();
    setState(() => _selectedMember = null);
    await showDialog<void>(
      context: context,
      builder: (_) => AppDialog(
        icon: Icons.mark_email_read_rounded,
        tone: AppDialogTone.success,
        title: local.invitationSent,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(local.invitationSentMessage(name, invite['season_name'] as String? ?? '')),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            _CopyValue(label: local.invitationId, value: '#${invite['id']}'),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            _CopyValue(label: local.invitationCode, value: invite['invite_code'] as String),
          ],
        ),
        actions: [AppDialogAction(label: local.done, onPressed: (dialogContext) => Navigator.of(dialogContext).pop())],
      ),
    );
    await _load();
  }

  /// The invitation list depends on the search text only.
  void _refreshFilters() {
    if (!mounted || _searchController.text == _builtSearch) return;
    setState(() => _builtSearch = _searchController.text);
  }

  /// The member field shows the dial-code picker for phone numbers only.
  void _refreshMemberField() {
    if (!mounted || _isPhoneQuery == _builtPhoneQuery) return;
    setState(() => _builtPhoneQuery = _isPhoneQuery);
  }

  String _filterOf(_ManagementSection section) => _statusFilters[section] ?? 'all';

  bool _matchesFilter(_ManagementSection section, String? status) {
    final filter = _filterOf(section);
    return filter == 'all' || status == filter;
  }

  Widget _filterField(_ManagementSection section) => _StatusFilterField(
        value: _filterOf(section),
        statuses: section.statuses,
        onChanged: (value) => setState(() => _statusFilters[section] = value),
      );

  List<Map<String, dynamic>> get _visibleMembers => _members.where((member) => _matchesFilter(_ManagementSection.members, member['state'] as String?)).toList();

  List<Map<String, dynamic>> get _visibleInvitations {
    final query = _searchController.text.trim().toLowerCase();
    final items = _invitations.where((invite) {
      final statusMatches = _matchesFilter(_ManagementSection.messInvitations, invite['status'] as String?);
      final textMatches = query.isEmpty || (invite['user_name'] as String? ?? '').toLowerCase().contains(query) || (invite['user_email'] as String? ?? '').toLowerCase().contains(query);
      return statusMatches && textMatches;
    }).toList();
    items.sort((a, b) {
      if (_sort == 'name') return (a['user_name'] as String? ?? '').toLowerCase().compareTo((b['user_name'] as String? ?? '').toLowerCase());
      final aDate = DateTime.tryParse(a['created_at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = DateTime.tryParse(b['created_at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      return _sort == 'oldest' ? aDate.compareTo(bDate) : bDate.compareTo(aDate);
    });
    return items;
  }

  Future<void> _revoke(int inviteId) async {
    final local = context.local;
    final confirmed = await showAppConfirmDialog(
      context,
      title: local.cancelInvitationTitle,
      message: local.cancelInvitationConfirm(inviteId),
      confirmLabel: local.revoke,
      cancelLabel: local.keep,
      icon: Icons.link_off_rounded,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busyInviteId = inviteId);
    try {
      await _service.revokeInvite(inviteId);
      if (mounted) context.showSuccessSnackBar(local.invitationRevoked);
      // Keep the row's spinner until the list shows the change.
      await _load();
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _busyInviteId = null);
    }
  }

  /// Approving asks which running season the user joins; rejecting asks to confirm.
  Future<void> _decide(Map<String, dynamic> request, {required bool accept}) async {
    final local = context.local;
    final requestId = request['id'] as int;
    final name = request['user_name'] as String? ?? local.member;
    String? seasonId;
    if (accept) {
      seasonId = await showSeasonPickerDialog(
        context,
        title: local.approveRequestTitle(name),
        message: local.chooseSeasonToJoin(name),
        confirmLabel: local.approve,
        seasons: _runningSeasons,
        initialSeasonId: _seasons?.currentSeasonId,
      );
      if (seasonId == null) return;
    } else {
      final confirmed = await showAppConfirmDialog(
        context,
        title: local.rejectRequestTitle(name),
        message: local.rejectRequestConfirm(name),
        confirmLabel: local.reject,
        icon: Icons.person_off_outlined,
        destructive: true,
      );
      if (!confirmed) return;
    }
    if (!mounted) return;

    final seasonName = _runningSeasons.where((season) => season.id == seasonId).firstOrNull?.name ?? '';
    setState(() => _busyRequestId = requestId);
    try {
      await _service.decideRequest(requestId, accept: accept, seasonId: seasonId);
      if (mounted) context.showSuccessSnackBar(accept ? local.requestApproved(name, seasonName) : local.requestRejected(name));
      // Keep the row's spinner until the list shows the change.
      await _load();
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _busyRequestId = null);
    }
  }

  /// The actions the signed-in [myRole] may take on [member]; the backend
  /// enforces the same rules. A temporary member can only have its records
  /// transferred to a real member (or be disabled).
  List<MemberAction> _actionsFor(Map<String, dynamic> member, {required String? myRole, required bool isMe}) {
    if (isMe || myRole == null) return const [];
    final role = member['role'] as String? ?? 'member';
    if (role == 'manager' || member['state'] == 'left') return const [];
    if (member['disabled'] == true) return const [MemberAction.enable];
    if (member['temporary'] == true) return const [MemberAction.transferRecords, MemberAction.disable];
    return [
      if (myRole == 'manager') ...[
        if (role == 'acting_manager') MemberAction.removeActingManager else MemberAction.makeActingManager,
        MemberAction.makePrimaryManager,
      ],
      MemberAction.disable,
    ];
  }

  Future<void> _onMemberAction(Map<String, dynamic> member, MemberAction action) async {
    final local = context.local;
    final name = member['name'] as String? ?? '';
    final membershipId = member['membership_id'] as int;
    final isActing = member['role'] == 'acting_manager';
    final currentActing = _members.where((m) => m['role'] == 'acting_manager' && m['state'] != 'left').firstOrNull;

    // Temp member: pick a real member of the mess, then confirm the transfer.
    if (action == MemberAction.transferRecords) return _transferRecords(member);

    if (action != MemberAction.enable) {
      final (title, body, confirmLabel) = switch (action) {
        MemberAction.disable => (local.disableMemberTitle(name), [local.disableMemberConfirm, if (isActing) local.disableActingManagerNote].join(' '), local.disable),
        MemberAction.makeActingManager => (
          local.makeActingManagerTitle(name),
          [local.makeActingManagerConfirm, if (currentActing != null) local.replaceActingManagerNote(currentActing['name'] as String? ?? '')].join(' '),
          local.confirm,
        ),
        MemberAction.removeActingManager => (local.removeActingManagerTitle(name), local.removeActingManagerConfirm, local.remove),
        MemberAction.makePrimaryManager => (local.transferOwnershipTitle(name), local.transferOwnershipConfirm, local.transfer),
        MemberAction.enable || MemberAction.transferRecords => ('', '', ''),
      };
      final destructive = action == MemberAction.disable || action == MemberAction.makePrimaryManager;
      final confirmed = await showAppConfirmDialog(
        context,
        title: title,
        message: body,
        confirmLabel: confirmLabel,
        destructive: destructive,
        tone: AppDialogTone.warning,
        icon: destructive ? Icons.warning_amber_rounded : Icons.manage_accounts_rounded,
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _busyMembershipId = membershipId);
    try {
      final success = switch (action) {
        MemberAction.disable => local.memberDisabledSuccess(name),
        MemberAction.enable => local.memberEnabledSuccess(name),
        MemberAction.makeActingManager => local.actingManagerAssigned(name),
        MemberAction.removeActingManager => local.actingManagerRemoved(name),
        MemberAction.makePrimaryManager => local.ownershipTransferred(name),
        MemberAction.transferRecords => '',
      };
      await switch (action) {
        MemberAction.disable => _service.disableMember(membershipId),
        MemberAction.enable => _service.enableMember(membershipId),
        MemberAction.makeActingManager => _service.makeActingManager(membershipId),
        MemberAction.removeActingManager => _service.removeActingManager(membershipId),
        MemberAction.makePrimaryManager => _service.transferOwnership(membershipId),
        MemberAction.transferRecords => Future.value(),
      };
      if (!mounted) return;
      context.showSuccessSnackBar(success);
      if (action == MemberAction.makePrimaryManager) {
        // Refresh the role after ownership changes.
        await context.read<AuthBloc>().refreshProfile();
        if (!mounted) return;
        context.go(AppRoutes.home);
        return;
      }
      // Keep the row's spinner until the list shows the change.
      final members = await _service.getManagerMembers(includeDisabled: true, includeLeft: true);
      if (mounted) setState(() => _members = members);
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _busyMembershipId = null);
    }
  }

  /// Asks the temporary member's name, which running season they join, then
  /// creates the stub account.
  Future<void> _addTemporaryMember() async {
    final local = context.local;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _TemporaryMemberDialog(),
    );
    if (name == null || !mounted) return;
    final seasonId = await showSeasonPickerDialog(
      context,
      title: local.addTemporaryMember,
      message: local.chooseSeasonToJoin(name),
      confirmLabel: local.add,
      seasons: _runningSeasons,
      initialSeasonId: _seasons?.currentSeasonId,
    );
    if (seasonId == null || !mounted) return;

    setState(() => _busyMembershipId = -1);
    try {
      await _service.createTemporaryMember(name, seasonId: seasonId);
      if (mounted) context.showSuccessSnackBar(local.temporaryMemberCreated(name));
      await _load();
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _busyMembershipId = null);
    }
  }

  /// Moves every meal, deposit and cost of the temporary [member] to a real
  /// member of the mess, across all seasons, and removes the temporary member.
  Future<void> _transferRecords(Map<String, dynamic> member) async {
    final local = context.local;
    final name = member['name'] as String? ?? local.member;
    final membershipId = member['membership_id'] as int;

    var targets = const <Map<String, dynamic>>[];
    setState(() => _busyMembershipId = membershipId);
    try {
      targets = await _service.getTransferTargets();
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
      return;
    } finally {
      if (mounted) setState(() => _busyMembershipId = null);
    }
    if (!mounted) return;
    if (targets.isEmpty) {
      context.showAlertSnackBar(local.transferTargetsEmpty);
      return;
    }

    final target = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _TransferTargetDialog(memberName: name, targets: targets),
    );
    if (target == null || !mounted) return;
    final targetName = target['name'] as String? ?? local.member;
    final confirmed = await showAppConfirmDialog(
      context,
      title: local.transferRecordsTitle(name),
      message: local.transferRecordsConfirm(name, targetName),
      confirmLabel: local.transfer,
      icon: Icons.move_up_rounded,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busyMembershipId = membershipId);
    try {
      final message = await _service.transferRecords(membershipId, target['id'] as String);
      if (mounted) context.showSuccessSnackBar(message.isNotEmpty ? message : local.transferRecordsDone(targetName));
      // Keep the row's spinner until the list shows the change.
      final members = await _service.getManagerMembers(includeDisabled: true, includeLeft: true);
      if (mounted) setState(() => _members = members);
    } catch (e) {
      if (mounted) context.showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _busyMembershipId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final myUserId = context.watch<AuthBloc>().state.maybeWhen(authenticated: (user) => user.id, orElse: () => null);
    final myRole = _status?.current?.role;
    final idle = _busyItem == null;
    final showWebAppBar = MainPageBody.showWebAppBar(context);
    final membershipsByMess = _membershipsByMess;
    final selectedMemberships = membershipsByMess[_selectedMembershipMessId] ?? const <MembershipSummaryEntity>[];
    /// Shown as "Label (n)" for the sections that have one, once the numbers are loaded.
    final counts = _status == null ? const <_ManagementSection, int>{} : <_ManagementSection, int>{
      _ManagementSection.memberships: membershipsByMess.length,
      _ManagementSection.invitations: _status?.invites.where((invite) => invite.status == 'pending').length ?? 0,
      _ManagementSection.requests: _status?.pendingRequests.length ?? 0,
      // Everyone still in the season: active and disabled, not those who left.
      _ManagementSection.members: _members.where((member) => member['state'] != 'left').length,
      _ManagementSection.messRequests: _requests.where((request) => request['status'] == 'pending').length,
    };
    return Scaffold(
      endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
      appBar: showWebAppBar ? null : AppBar(
        leading: const HomeBackButton(),
        title: Text(context.local.membership),
      ),
      body: MainPageBody(
        title: context.local.membership,
        child: AppPageScrollView(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedTabBar<_ManagementSection>(
                    tabs: [
                      for (final item in _ManagementSection.values.where((s) => _canManage || !s.isMessSide))
                        PillTab(value: item, label: counts[item] == null ? item.label(context) : '${item.label(context)} (${counts[item]})'),
                    ],
                    selected: _section,
                    onChanged: (section) => setState(() {
                      _section = section;
                      if (section == _ManagementSection.memberships) _selectedMembershipMessId = null;
                    }),
                  ),
                  const SizedBox(height: Dimensions.spaceLarge),
                  if (_section == _ManagementSection.memberships)
                    _ManagePanel(
                      title: selectedMemberships.isEmpty ? context.local.myMemberships : selectedMemberships.first.messName,
                      icon: Icons.badge_rounded,
                      onBack: _selectedMembershipMessId == null ? null : () => setState(() => _selectedMembershipMessId = null),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_loading && _status == null)
                            const Center(child: AppLoader())
                          else if (membershipsByMess.isEmpty)
                            AppEmptyState(title: context.local.noMembershipsYet, icon: Icons.groups_outlined)
                          else if (_selectedMembershipMessId == null) ...[
                            Text(context.local.membershipSelectMess, style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor)),
                            const SizedBox(height: Dimensions.paddingSizeDefault),
                            for (final entry in membershipsByMess.entries)
                              Padding(
                                padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                                child: _MembershipMessTile(
                                  messId: entry.key,
                                  messName: entry.value.first.messName,
                                  messImageUrl: entry.value.first.messImageUrl,
                                  seasonCount: entry.value.length,
                                  isCurrent: entry.value.any((membership) => membership.isCurrent),
                                  onTap: () => setState(() => _selectedMembershipMessId = entry.key),
                                ),
                              ),
                          ] else ...[
                            _filterField(_ManagementSection.memberships),
                            const SizedBox(height: Dimensions.paddingSizeLarge),
                            if (!selectedMemberships.any((membership) => _matchesFilter(_ManagementSection.memberships, membership.status)))
                              AppEmptyState(title: context.local.noMatchingRecords, icon: Icons.search_off_rounded)
                            else
                              for (final membership in selectedMemberships.where((membership) => _matchesFilter(_ManagementSection.memberships, membership.status)))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                                  child: MyMembershipTile(
                                    membership: membership,
                                    busy: _busyItem == 'switch:${membership.messId}:${membership.seasonId}',
                                    onSwitch: idle ? () => _switchTo(membership) : null,
                                    showMessName: false,
                                  ),
                                ),
                          ],
                          const SizedBox(height: Dimensions.paddingSizeSmall),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: OutlinedButton.icon(onPressed: () => context.push(AppRoutes.joinMess), icon: const Icon(Icons.group_add_rounded), label: Text(context.local.joinMess)),
                          ),
                        ],
                      ),
                    )
                  else if (_section == _ManagementSection.invitations)
                    _ManagePanel(
                      title: context.local.invitations,
                      icon: Icons.mark_email_unread_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _filterField(_ManagementSection.invitations),
                          const SizedBox(height: Dimensions.paddingSizeLarge),
                          if (_status == null)
                            const Center(child: AppLoader())
                          else if ((_status?.invites ?? const []).isEmpty)
                            AppEmptyState(title: context.local.noInvitationsForYou, icon: Icons.mail_outline_rounded)
                          else if (!_status!.invites.any((invite) => _matchesFilter(_ManagementSection.invitations, invite.status)))
                            AppEmptyState(title: context.local.noMatchingRecords, icon: Icons.search_off_rounded)
                          else
                            for (final invite in _status!.invites.where((invite) => _matchesFilter(_ManagementSection.invitations, invite.status)))
                              MessItemTile(
                                messName: invite.messName,
                                imageUrl: invite.messImageUrl,
                                subtitle: [
                                  invite.seasonName == null ? context.local.inviteCode(invite.inviteCode) : context.local.invitationSeasonCode(invite.seasonName!, invite.inviteCode),
                                  ?_expiryLabel(context, invite.status, invite.expiresAt),
                                ].join(' · '),
                                busy: _busyItem == 'invite:${invite.id}',
                                actions: invite.status == 'pending'
                                    ? [
                                        TextButton(onPressed: idle ? () => _declineInvite(invite) : null, child: Text(context.local.decline)),
                                        FilledButton(onPressed: idle ? () => _acceptInvite(invite) : null, child: Text(context.local.accept)),
                                      ]
                                    : [_StatusChip(status: invite.status)],
                              ),
                        ],
                      ),
                    )
                  else if (_section == _ManagementSection.requests)
                    _ManagePanel(
                      title: context.local.joinRequests,
                      icon: Icons.outgoing_mail,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _filterField(_ManagementSection.requests),
                          const SizedBox(height: Dimensions.paddingSizeLarge),
                          if (_status == null)
                            const Center(child: AppLoader())
                          else if ((_status?.joinRequests ?? const []).isEmpty)
                            AppEmptyState(title: context.local.noJoinRequestsSent, icon: Icons.person_add_alt_rounded)
                          else if (!_status!.joinRequests.any((request) => _matchesFilter(_ManagementSection.requests, request.status)))
                            AppEmptyState(title: context.local.noMatchingRecords, icon: Icons.search_off_rounded)
                          else
                            for (final request in _status!.joinRequests.where((request) => _matchesFilter(_ManagementSection.requests, request.status)))
                              MessItemTile(
                                messName: request.messName,
                                imageUrl: request.messImageUrl,
                                subtitle: switch (request) {
                                  JoinRequestSummaryEntity(status: 'pending') => [context.local.waitingForApproval, ?_expiryLabel(context, request.status, request.expiresAt)].join(' · '),
                                  JoinRequestSummaryEntity(status: 'approved', :final seasonName?) => context.local.approvedForSeason(seasonName),
                                  _ => _statusLabel(context, request.status),
                                },
                                busy: _busyItem == 'request:${request.id}',
                                actions: request.status == 'pending'
                                    ? [TextButton(onPressed: idle ? () => _cancelRequest(request) : null, style: TextButton.styleFrom(foregroundColor: context.customThemeColors.errorColor), child: Text(context.local.cancel))]
                                    : [_StatusChip(status: request.status)],
                              ),
                        ],
                      ),
                    )
                  else if (_section == _ManagementSection.messInvitations) ...[
                    _ManagePanel(
                    title: context.local.uiInviteAMember,
                    icon: Icons.person_add_alt_1_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final field = TextField(controller: _emailController, focusNode: _memberFocusNode, keyboardType: TextInputType.emailAddress, onSubmitted: (_) => _findMember(), decoration: InputDecoration(labelText: context.local.uiMemberEmailOrPhone, hintText: context.local.uiEnterExactAccountDetails, prefixIcon: _isPhoneQuery ? Padding(padding: const EdgeInsets.only(left: Dimensions.paddingSizeSmall), child: CodePickerWidget(onChanged: (code) => _dialCode = code.dialCode ?? _dialCode, initialSelection: _dialCode, favorite: [_dialCode], showDropDownButton: true, showFlagMain: true, dialogBackgroundColor: context.theme.scaffoldBackgroundColor)) : null));
                            final button = FilledButton.icon(onPressed: _findingMember ? null : _findMember, icon: _findingMember ? const SizedBox(width: Dimensions.iconSizeSmall, height: Dimensions.iconSizeSmall, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.search_rounded), label: Text(context.local.uiFindMember));
                            if (constraints.maxWidth >= 560) return Row(children: [Expanded(child: field), const SizedBox(width: Dimensions.paddingSizeDefault), button]);
                            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: Dimensions.paddingSizeDefault), button]);
                          },
                        ),
                        if (_selectedMember != null) ...[
                          const SizedBox(height: Dimensions.paddingSizeLarge),
                          _MemberPreview(
                            member: _selectedMember!,
                            hasRunningSeason: _runningSeasons.isNotEmpty,
                            sending: _sendingInvite,
                            onCancel: () => setState(() {
                              _selectedMember = null;
                              _emailController.clear();
                            }),
                            onSend: _invite,
                          ),
                        ],
                      ],
                    ),
                    ),
                    const SizedBox(height: Dimensions.spaceLarge),
                    _ManagePanel(
                    title: context.local.uiInvitationList,
                    icon: Icons.mail_outline_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final search = TextField(controller: _searchController, decoration: InputDecoration(prefixIcon: Icon(Icons.search_rounded), labelText: context.local.uiSearchInvitations));
                            final status = _filterField(_ManagementSection.messInvitations);
                            final sort = DropdownButtonFormField<String>(
                              initialValue: _sort,
                              decoration: InputDecoration(labelText: context.local.uiSortBy),
                              items: [DropdownMenuItem(value: 'newest', child: Text(context.local.uiNewest)), DropdownMenuItem(value: 'oldest', child: Text(context.local.uiOldest)), DropdownMenuItem(value: 'name', child: Text(context.local.uiName))],
                              onChanged: (value) => setState(() => _sort = value ?? 'newest'),
                            );
                            if (constraints.maxWidth >= 680) return Row(children: [Expanded(flex: 2, child: search), const SizedBox(width: Dimensions.paddingSizeDefault), Expanded(child: status), const SizedBox(width: Dimensions.paddingSizeDefault), Expanded(child: sort)]);
                            return Column(children: [search, const SizedBox(height: Dimensions.paddingSizeDefault), Row(children: [Expanded(child: status), const SizedBox(width: Dimensions.paddingSizeDefault), Expanded(child: sort)])]);
                          },
                        ),
                        const SizedBox(height: Dimensions.paddingSizeLarge),
                        if (_loading)
                          const Center(child: AppLoader())
                        else if (_visibleInvitations.isEmpty)
                          AppEmptyState(title: context.local.noMatchingRecords, icon: Icons.search_off_rounded)
                        else
                          for (final invite in _visibleInvitations)
                            _InvitationTile(
                              invite: invite,
                              busy: _busyInviteId == invite['id'],
                              onRevoke: _busyInviteId == null ? () => _revoke(invite['id'] as int) : null,
                            ),
                      ],
                    ),
                    ),
                  ] else if (_section == _ManagementSection.messRequests)
                    _ManagePanel(
                      title: context.local.messJoinRequests,
                      icon: Icons.group_add_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _filterField(_ManagementSection.messRequests),
                          const SizedBox(height: Dimensions.paddingSizeLarge),
                          if (_loading)
                            const Center(child: AppLoader())
                          else if (!_requests.any((request) => _matchesFilter(_ManagementSection.messRequests, request['status'] as String?)))
                            AppEmptyState(title: context.local.noMatchingRecords, icon: Icons.search_off_rounded)
                          else
                            for (final request in _requests.where((request) => _matchesFilter(_ManagementSection.messRequests, request['status'] as String?)))
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(request['user_name'] as String? ?? context.local.member, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text(
                                  [
                                    request['user_email'] as String? ?? '',
                                    if (request['season_name'] case final String season) context.local.seasonName(season),
                                    ?_expiryLabel(context, request['status'] as String?, _expiresAt(request)),
                                  ].where((part) => part.isNotEmpty).join(' · '),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: _busyRequestId == request['id']
                                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                    : request['status'] == 'pending'
                                    ? Wrap(
                                        spacing: Dimensions.paddingSizeExtraSmall,
                                        children: [
                                          IconButton(tooltip: context.local.reject, onPressed: _busyRequestId == null ? () => _decide(request, accept: false) : null, icon: Icon(Icons.close_rounded, color: colors.errorColor)),
                                          IconButton(tooltip: context.local.approve, onPressed: _busyRequestId == null ? () => _decide(request, accept: true) : null, icon: Icon(Icons.check_rounded, color: colors.successColor)),
                                        ],
                                      )
                                    : _StatusChip(status: request['status'] as String? ?? ''),
                              ),
                        ],
                      ),
                    )
                  else
                    _ManagePanel(
                      title: context.local.uiExistingMembers,
                      icon: Icons.groups_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TemporaryMemberBanner(onAdd: _addTemporaryMember),
                          const SizedBox(height: Dimensions.paddingSizeLarge),
                          _filterField(_ManagementSection.members),
                          const SizedBox(height: Dimensions.paddingSizeLarge),
                          if (_loading)
                            const Center(child: AppLoader())
                          else if (_visibleMembers.isEmpty)
                            AppEmptyState(title: context.local.noMatchingRecords, icon: Icons.search_off_rounded)
                          else
                            for (final (i, member) in _visibleMembers.indexed) ...[
                              if (i > 0) Divider(height: 1, color: colors.dividerColor.withValues(alpha: 0.3)),
                              Builder(
                                builder: (context) {
                                  final isMe = member['id'] == myUserId;
                                  return ManagedMemberTile(
                                    name: member['name'] as String? ?? '',
                                    photoUrl: member['photo'] as String?,
                                    email: member['email'] as String? ?? '',
                                    phone: member['phone'] as String? ?? '',
                                    role: member['role'] as String? ?? 'member',
                                    disabled: member['disabled'] == true,
                                    left: member['state'] == 'left',
                                    temporary: member['temporary'] == true,
                                    isMe: isMe,
                                    actions: _actionsFor(member, myRole: myRole, isMe: isMe),
                                    busy: _busyMembershipId == member['membership_id'],
                                    // One action at a time.
                                    onAction: _busyMembershipId == null ? (action) => _onMemberAction(member, action) : null,
                                  );
                                },
                              ),
                            ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

/// User side first (everyone), then the mess side (manager / acting manager).
enum _ManagementSection {
  memberships,
  invitations,
  requests,
  members,
  messInvitations,
  messRequests;

  bool get isMessSide => index >= _ManagementSection.members.index;

  /// The statuses its list can be filtered by (besides "All").
  List<String> get statuses => switch (this) {
    _ManagementSection.memberships || _ManagementSection.members => const ['active', 'disabled', 'left'],
    _ManagementSection.invitations || _ManagementSection.messInvitations => const ['pending', 'accepted', 'declined', 'revoked', 'expired'],
    _ManagementSection.requests || _ManagementSection.messRequests => const ['pending', 'approved', 'rejected', 'cancelled', 'expired'],
  };

  String label(BuildContext context) => switch (this) {
    _ManagementSection.memberships => context.local.myMemberships,
    _ManagementSection.invitations => context.local.invitations,
    _ManagementSection.requests => context.local.joinRequests,
    _ManagementSection.members => context.local.members,
    _ManagementSection.messInvitations => context.local.messInvitations,
    _ManagementSection.messRequests => context.local.messJoinRequests,
  };
}

class _ManagePanel extends StatelessWidget {
  const _ManagePanel({required this.title, required this.icon, required this.child, this.onBack});

  final String title;
  final IconData icon;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(color: colors.surfaceColor, borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge), border: Border.all(color: colors.borderColor)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Row(children: [if (onBack == null) Icon(icon, color: colors.primaryColor) else IconButton(key: const ValueKey('membership-all-messes-back'), onPressed: onBack, tooltip: context.local.membershipAllMesses, icon: Icon(Icons.arrow_back_rounded, color: colors.primaryColor), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 24, minHeight: 40)), const SizedBox(width: Dimensions.paddingSizeSmall), Expanded(child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeLarge)))]), const SizedBox(height: Dimensions.paddingSizeLarge), child]),
    );
  }
}

class _MembershipMessTile extends StatelessWidget {
  const _MembershipMessTile({required this.messId, required this.messName, required this.seasonCount, required this.isCurrent, required this.onTap, this.messImageUrl = ''});

  final int messId;
  final String messName;
  final String messImageUrl;
  final int seasonCount;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Material(
      color: isCurrent ? colors.primaryColor.withValues(alpha: 0.06) : Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge), side: BorderSide(color: isCurrent ? colors.primaryColor.withValues(alpha: 0.5) : colors.borderColor.withValues(alpha: 0.4))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('membership-mess-$messId'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          child: Row(children: [
            MessAvatar(name: messName, color: colors.primaryColor, size: 44, imageUrl: messImageUrl),
            const SizedBox(width: Dimensions.paddingSizeDefault),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(messName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor)),
              Text(context.local.membershipSeasonCount(seasonCount), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textHintColor)),
            ])),
            if (isCurrent) ...[
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Icon(Icons.check_circle_rounded, size: Dimensions.iconSizeSmall, color: colors.primaryColor),
            ],
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Icon(Icons.chevron_right_rounded, color: colors.textHintColor),
          ]),
        ),
      ),
    );
  }
}

class _InvitationTile extends StatelessWidget {
  const _InvitationTile({required this.invite, required this.onRevoke, this.busy = false});

  final Map<String, dynamic> invite;

  /// Null while another invitation is being cancelled.
  final VoidCallback? onRevoke;

  /// Shows a spinner in place of the cancel button.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final invitationStatus = invite['status'] as String? ?? 'pending';
    final status = invitationStatus.isEmpty ? 'pending' : invitationStatus;
    final season = invite['season_name'] as String?;
    return Container(
      margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(border: Border.all(color: colors.borderColor), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
      child: Row(
        children: [
          AppUserAvatar(name: invite['user_name'] as String? ?? '', photoUrl: invite['user_photo'] as String?, radius: 20),
          const SizedBox(width: Dimensions.paddingSizeDefault),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invite['user_name'] as String? ?? context.local.member, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedSemiBold),
                Text(invite['user_email'] as String? ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor, fontSize: Dimensions.fontSizeSmall)),
                Text(['#${invite['id']}', if (season != null) context.local.seasonName(season), ?_expiryLabel(context, status, _expiresAt(invite))].join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor, fontSize: Dimensions.fontSizeSmall)),
              ],
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          _StatusChip(status: status),
          if (busy)
            const Padding(padding: EdgeInsets.all(Dimensions.paddingSizeSmall), child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)))
          else if (status == 'pending')
            IconButton(tooltip: context.local.cancelInvitation, onPressed: onRevoke, icon: Icon(Icons.cancel_outlined, color: colors.errorColor)),
        ],
      ),
    );
  }
}

/// Status filter for a management list: "All" plus the given [statuses].
class _StatusFilterField extends StatelessWidget {
  const _StatusFilterField({required this.value, required this.statuses, required this.onChanged});

  final String value;
  final List<String> statuses;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: context.local.statusFilter),
      items: [
        DropdownMenuItem(value: 'all', child: Text(context.local.filterAll, maxLines: 1, overflow: TextOverflow.ellipsis)),
        for (final status in statuses) DropdownMenuItem(value: status, child: Text(_statusLabel(context, status), maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (value) => onChanged(value ?? 'all'),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Dimensions.radiusExtra2Large)),
      child: Text(_statusLabel(context, status), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedSemiBold.copyWith(color: color, fontSize: Dimensions.fontSizeSmall)),
    );
  }
}

String _statusLabel(BuildContext context, String status) => switch (status) {
  'pending' => context.local.statusPending,
  'accepted' => context.local.statusAccepted,
  'declined' => context.local.statusDeclined,
  'revoked' || 'cancelled' => context.local.statusCancelled,
  'approved' => context.local.statusApproved,
  'rejected' => context.local.statusRejected,
  'active' => context.local.statusActive,
  'disabled' => context.local.disabled,
  'left' => context.local.membershipLeft,
  'expired' => context.local.statusExpired,
  'temporary' => context.local.temporary,
  _ => status,
};

/// "Expires …" for a pending invitation / join request (they expire 7 days
/// after being sent), else null.
String? _expiryLabel(BuildContext context, String? status, DateTime? expiresAt) =>
    status == 'pending' && expiresAt != null ? context.local.expiresOn(MessFormatters.date(expiresAt)) : null;

/// `expires_at` of an admin invitation / join request map.
DateTime? _expiresAt(Map<String, dynamic> item) => DateTime.tryParse(item['expires_at'] as String? ?? '')?.toLocal();

Color _statusColor(BuildContext context, String status) {
  final colors = context.customThemeColors;
  return switch (status) {
    'accepted' || 'approved' || 'active' => colors.successColor,
    'pending' => colors.warningColor,
    'left' || 'cancelled' || 'revoked' || 'expired' => colors.textHintColor,
    _ => colors.errorColor,
  };
}

class _MemberPreview extends StatelessWidget {
  const _MemberPreview({required this.member, required this.hasRunningSeason, required this.sending, required this.onCancel, required this.onSend});

  final Map<String, dynamic> member;

  /// Whether the mess has a running season to invite into.
  final bool hasRunningSeason;

  /// The invitation is being sent: the send button shows a spinner.
  final bool sending;
  final VoidCallback onCancel;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final local = context.local;
    final available = member['available'] == true;
    final availability = available
        ? local.availableToInvite
        : hasRunningSeason
        ? local.inAllRunningSeasons
        : local.noRunningSeason;
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(color: colors.primaryColor.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(Dimensions.radiusLarge), border: Border.all(color: colors.primaryColor.withValues(alpha: 0.25))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppUserAvatar(name: member['name'] as String? ?? '', photoUrl: member['photo'] as String?, radius: 26),
              const SizedBox(width: Dimensions.paddingSizeDefault),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member['name'] as String? ?? local.member, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
                    Text(member['email'] as String? ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor)),
                    if ((member['phone'] as String? ?? '').isNotEmpty) Text(member['phone'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor, fontSize: Dimensions.fontSizeSmall)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),
          Text(availability, style: AppTextStyles.sfProRoundedMedium.copyWith(color: available ? colors.successColor : colors.errorColor)),
          const SizedBox(height: Dimensions.paddingSizeDefault),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: Dimensions.paddingSizeSmall,
            runSpacing: Dimensions.paddingSizeSmall,
            children: [
              OutlinedButton(onPressed: sending ? null : onCancel, style: appCancelButtonStyle(context), child: Text(local.cancel)),
              FilledButton.icon(
                onPressed: available && !sending ? onSend : null,
                icon: sending ? const SizedBox.square(dimension: Dimensions.iconSizeSmall, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
                label: Text(local.invite),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CopyValue extends StatelessWidget {
  const _CopyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Container(
      padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, Dimensions.paddingSizeSmall, Dimensions.paddingSizeExtraSmall, Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(color: colors.backgroundColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault), border: Border.all(color: colors.borderColor)),
      child: Row(
        children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor, fontSize: Dimensions.fontSizeExtraSmall)), SelectableText(value, maxLines: 1, style: AppTextStyles.sfProRoundedSemiBold)])),
          IconButton(
            tooltip: context.local.copy,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: value));
              if (context.mounted) context.showSuccessSnackBar(context.local.copiedToClipboard);
            },
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
    );
  }
}

/// Asks the name of the temporary member to add; confirms with the trimmed
/// name (or `null` when dismissed).
class _TemporaryMemberDialog extends StatefulWidget {
  const _TemporaryMemberDialog();

  @override
  State<_TemporaryMemberDialog> createState() => _TemporaryMemberDialogState();
}

class _TemporaryMemberDialogState extends State<_TemporaryMemberDialog> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final local = context.local;
    final colors = context.customThemeColors;
    return AppDialog(
      icon: Icons.person_add_alt_rounded,
      title: local.addTemporaryMember,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            maxLength: 150,
            decoration: InputDecoration(labelText: local.temporaryMemberNameLabel),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),
          Text(local.temporaryMemberHint, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor)),
        ],
      ),
      actions: [
        AppDialogAction(label: local.cancel, style: AppDialogActionStyle.secondary, onPressed: (dialogContext) => Navigator.of(dialogContext).pop()),
        AppDialogAction(
          label: local.add,
          onPressed: _nameController.text.trim().isEmpty ? null : (dialogContext) => Navigator.of(dialogContext).pop(_nameController.text.trim()),
        ),
      ],
    );
  }
}

/// Lets the manager pick the real member that a temporary member's records
/// move to; confirms with the chosen target (or `null` when dismissed).
class _TransferTargetDialog extends StatefulWidget {
  const _TransferTargetDialog({required this.memberName, required this.targets});

  /// The temporary member whose records are transferred.
  final String memberName;
  final List<Map<String, dynamic>> targets;

  @override
  State<_TransferTargetDialog> createState() => _TransferTargetDialogState();
}

class _TransferTargetDialogState extends State<_TransferTargetDialog> {
  Map<String, dynamic>? _selected;

  @override
  Widget build(BuildContext context) {
    final local = context.local;
    final colors = context.customThemeColors;
    return AppDialog(
      icon: Icons.move_up_rounded,
      title: local.transferTargetsTitle,
      message: local.transferTargetsHint(widget.memberName),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 360),
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.targets.length,
          itemBuilder: (context, index) {
            final target = widget.targets[index];
            final selected = _selected == target;
            final seasons = (target['memberships'] as List<dynamic>? ?? []).map((membership) => membership is Map<String, dynamic> ? membership['season_name'] as String? ?? '' : '').where((name) => name.isNotEmpty).join(' · ');
            return Padding(
              padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
              child: Material(
                color: selected ? colors.primaryColor.withValues(alpha: 0.06) : Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge), side: BorderSide(color: selected ? colors.primaryColor.withValues(alpha: 0.5) : colors.borderColor)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => setState(() => _selected = target),
                  child: Padding(
                    padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                    child: Row(
                      children: [
                        AppUserAvatar(name: target['name'] as String? ?? '', photoUrl: target['photo'] as String?, radius: 20),
                        const SizedBox(width: Dimensions.paddingSizeDefault),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(target['name'] as String? ?? local.member, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
                              Text(seasons, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textHintColor)),
                            ],
                          ),
                        ),
                        if (selected) Icon(Icons.check_circle_rounded, color: colors.primaryColor),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        AppDialogAction(label: local.cancel, style: AppDialogActionStyle.secondary, onPressed: (dialogContext) => Navigator.of(dialogContext).pop()),
        AppDialogAction(label: local.transfer, onPressed: _selected == null ? null : (dialogContext) => Navigator.of(dialogContext).pop(_selected)),
      ],
    );
  }
}
