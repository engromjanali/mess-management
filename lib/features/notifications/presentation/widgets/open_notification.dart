import 'package:mess_pilot/features/notifications/domain/entities/notification_open_entity.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/notification_kind.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/notification_destination.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/app_dialog.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/membership/presentation/bloc/membership_cubit.dart';
import 'package:mess_pilot/features/membership/presentation/widgets/season_switch.dart';

/// Takes the user where a tapped notification leads, switching to its season
/// first when it belongs to another one. [showing] is called right before
/// something appears. Errors are thrown to the caller.
Future<void> openNotificationResult(BuildContext context, NotificationOpenResult result, {required VoidCallback showing}) async {
  final destination = NotificationDestination.parse(result.route);
  if (result.status != NotificationOpenStatus.changeSeason) showing();
  switch (result.status) {
    case NotificationOpenStatus.ready:
      if (destination == null) return _explain(context, result, result.reason);
      if (_changesMembership(result.type)) {
        await context.read<AuthBloc>().refreshProfile();
        if (!context.mounted) return;
        await context.read<MembershipCubit>().load();
        if (!context.mounted) return;
      }
      return destination.open(context);
    case NotificationOpenStatus.changeSeason:
      final messId = result.messId;
      final seasonId = result.seasonId;
      // Without these the user has to pick the season themselves.
      if (destination == null || messId == null || seasonId == null) {
        showing();
        return _askToChangeSeason(context, result);
      }
      final router = GoRouter.of(context);
      await context.read<MembershipCubit>().switchSeason(membershipId: result.membershipId, messId: messId, seasonId: seasonId);
      if (!context.mounted) return;
      await announceSeasonSwitch(context, messName: result.messName ?? '', seasonName: result.seasonName ?? '');
      showing();
      // Home first, so every screen loads the new season and Back has a place to go.
      router.go(AppRoutes.home);
      await WidgetsBinding.instance.endOfFrame;
      final overlay = router.routerDelegate.navigatorKey.currentState?.overlay?.context;
      if (overlay != null && overlay.mounted) await destination.open(overlay);
    case NotificationOpenStatus.unavailable:
      return _explain(context, result, result.reason);
  }
}

/// Whether this news changes the signed-in user's role or memberships.
bool _changesMembership(String type) => const ['join.', 'role.', 'member.'].any(type.startsWith);

Widget _popupBody(BuildContext context, NotificationOpenResult result, String message) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
  Text(notificationKind(result.type).title?.call(context) ?? result.title, style: context.textTheme.titleMedium),
  const SizedBox(height: 12),
  Text(notificationKind(result.type).body?.call(context, result.params) ?? result.description),
  const SizedBox(height: 20),
  Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
  if (result.seasonName != null) ...[const SizedBox(height: 12), Text(context.local.seasonName(result.seasonName!))],
]);

Future<void> _explain(BuildContext context, NotificationOpenResult result, String? reason) => showAppDialogOrSheet<void>(context, (asSheet) => AppDialog(
  asSheet: asSheet,
  icon: Icons.lock_outline_rounded,
  tone: AppDialogTone.warning,
  title: context.local.uiNotifications,
  content: _popupBody(context, result, reason ?? context.local.notificationAccessUnavailable),
  actions: [AppDialogAction(label: context.local.cancel, style: AppDialogActionStyle.secondary, onPressed: (dialogContext) => Navigator.pop(dialogContext))],
));

Future<void> _askToChangeSeason(BuildContext context, NotificationOpenResult result) => showAppDialogOrSheet<void>(context, (asSheet) => AppDialog(
  asSheet: asSheet,
  icon: Icons.swap_horiz_rounded,
  tone: AppDialogTone.info,
  title: context.local.uiNotifications,
  content: _popupBody(context, result, context.local.notificationChangeSeason),
  actions: [
    AppDialogAction(label: context.local.cancel, style: AppDialogActionStyle.secondary, onPressed: (dialogContext) => Navigator.pop(dialogContext)),
    AppDialogAction(
      label: context.local.notificationChooseSeason,
      icon: Icons.event_available_rounded,
      onPressed: (dialogContext) {
        Navigator.pop(dialogContext);
        context.push(AppRoutes.manageMembership);
      },
    ),
  ],
));
