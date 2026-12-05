import 'package:mess_pilot/core/helpers/api_date.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/custom_theme_colors.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_entity.dart';

/// How one type of notification looks. A new type is one entry in [_kinds].
class NotificationKind {
  const NotificationKind({required this.icon, required this.status, this.title, this.body});

  final IconData icon;
  final AppStatus status;

  /// The title in the app's language; without it the server's text is shown.
  final String Function(BuildContext context)? title;

  /// The text built from the notification's params, null when they are missing.
  final String? Function(BuildContext context, Map<String, dynamic> params)? body;

  String titleOf(BuildContext context, AppNotification notification) => title?.call(context) ?? notification.title;

  String bodyOf(BuildContext context, AppNotification notification) => body?.call(context, notification.params) ?? notification.description;
}

final _dateFormat = DateFormat('dd MMM yyyy', 'en');

String? _date(Map<String, dynamic> params) {
  final value = tryParseApiDay(params['date']);
  return value == null ? null : _dateFormat.format(value);
}

String? _mealBody(BuildContext context, Map<String, dynamic> params) {
  final date = _date(params);
  if (date == null || params['breakfast'] == null || params['lunch'] == null || params['dinner'] == null) return null;
  return context.local.notificationMealBody(date, '${params['breakfast']}', '${params['lunch']}', '${params['dinner']}');
}

String? _mealDeletedBody(BuildContext context, Map<String, dynamic> params) {
  final date = _date(params);
  return date == null ? null : context.local.notificationMealDeletedBody(date);
}

String? _amountBody(BuildContext context, Map<String, dynamic> params) {
  final date = _date(params);
  return date == null || params['amount'] == null ? null : context.local.notificationAmountBody('${params['amount']}', date);
}

String? _costBody(BuildContext context, Map<String, dynamic> params) {
  final date = _date(params);
  return date == null ? null : context.local.notificationCostBody(date);
}

String? _pollBody(BuildContext context, Map<String, dynamic> params) => params['title'] as String?;

/// A text about a date, null when the date is missing.
String? Function(BuildContext, Map<String, dynamic>) _dated(String Function(AppLocalizations local, String date) text) => (context, params) {
  final date = _date(params);
  return date == null ? null : text(context.local, date);
};

/// A text built from the params named [keys], null when one is missing.
String? Function(BuildContext, Map<String, dynamic>) _named(List<String> keys, String Function(AppLocalizations local, List<String> values) text) => (context, params) {
  if (keys.any((key) => params[key] == null)) return null;
  return text(context.local, [for (final key in keys) '${params[key]}']);
};

final Map<String, NotificationKind> _kinds = {
  'notice.created': NotificationKind(icon: Icons.campaign_outlined, status: AppStatus.info, title: (context) => context.local.notificationNewNotice),
  'meal.added': NotificationKind(icon: Icons.restaurant_rounded, status: AppStatus.success, title: (context) => context.local.notificationMealAdded, body: _mealBody),
  'meal.updated': NotificationKind(icon: Icons.restaurant_rounded, status: AppStatus.info, title: (context) => context.local.notificationMealUpdated, body: _mealBody),
  'meal.deleted': NotificationKind(icon: Icons.no_meals_rounded, status: AppStatus.error, title: (context) => context.local.notificationMealDeleted, body: _mealDeletedBody),
  'deposit.added': NotificationKind(icon: Icons.account_balance_wallet_outlined, status: AppStatus.success, title: (context) => context.local.notificationDepositAdded, body: _amountBody),
  'deposit.updated': NotificationKind(icon: Icons.account_balance_wallet_outlined, status: AppStatus.info, title: (context) => context.local.notificationDepositUpdated, body: _amountBody),
  'deposit.deleted': NotificationKind(icon: Icons.money_off_rounded, status: AppStatus.error, title: (context) => context.local.notificationDepositDeleted, body: _amountBody),
  'fund.added': NotificationKind(icon: Icons.savings_outlined, status: AppStatus.info, title: (context) => context.local.notificationFundAdded, body: _amountBody),
  'cost.added': NotificationKind(icon: Icons.shopping_basket_outlined, status: AppStatus.info, title: (context) => context.local.notificationCostAdded, body: _costBody),
  'cost.updated': NotificationKind(icon: Icons.shopping_basket_outlined, status: AppStatus.info, title: (context) => context.local.notificationCostUpdated, body: _dated((local, date) => local.notificationCostUpdatedBody(date))),
  'cost.deleted': NotificationKind(icon: Icons.remove_shopping_cart_outlined, status: AppStatus.error, title: (context) => context.local.notificationCostDeleted, body: _dated((local, date) => local.notificationCostDeletedBody(date))),
  'poll.created': NotificationKind(icon: Icons.how_to_vote_outlined, status: AppStatus.info, title: (context) => context.local.notificationPollCreated, body: _pollBody),
  'poll.closed': NotificationKind(icon: Icons.lock_outline_rounded, status: AppStatus.warning, title: (context) => context.local.notificationPollClosed, body: _pollBody),
  'poll.cancelled': NotificationKind(icon: Icons.cancel_outlined, status: AppStatus.error, title: (context) => context.local.notificationPollCancelled, body: _pollBody),
  'meal_request.opened': NotificationKind(icon: Icons.event_available_rounded, status: AppStatus.info, title: (context) => context.local.notificationMealRequestOpened, body: _dated((local, date) => local.notificationMealRequestOpenedBody(date))),
  'meal_request.closed': NotificationKind(icon: Icons.event_busy_rounded, status: AppStatus.warning, title: (context) => context.local.notificationMealRequestClosed, body: _dated((local, date) => local.notificationMealRequestClosedBody(date))),
  'join.approved': NotificationKind(icon: Icons.how_to_reg_outlined, status: AppStatus.success, title: (context) => context.local.notificationJoinApproved, body: _named(['mess', 'season'], (local, values) => local.notificationJoinApprovedBody(values[0], values[1]))),
  'join.rejected': NotificationKind(icon: Icons.person_off_outlined, status: AppStatus.error, title: (context) => context.local.notificationJoinRejected, body: _named(['mess'], (local, values) => local.notificationJoinRejectedBody(values[0]))),
  'role.acting_assigned': NotificationKind(icon: Icons.admin_panel_settings_outlined, status: AppStatus.warning, title: (context) => context.local.notificationActingAssigned, body: _named(['mess'], (local, values) => local.notificationActingAssignedBody(values[0]))),
  'role.acting_removed': NotificationKind(icon: Icons.remove_moderator_outlined, status: AppStatus.warning, title: (context) => context.local.notificationActingRemoved, body: _named(['mess'], (local, values) => local.notificationActingRemovedBody(values[0]))),
  'role.manager': NotificationKind(icon: Icons.workspace_premium_outlined, status: AppStatus.warning, title: (context) => context.local.notificationManagerAssigned, body: _named(['mess'], (local, values) => local.notificationManagerAssignedBody(values[0]))),
  'member.disabled': NotificationKind(icon: Icons.block_rounded, status: AppStatus.error, title: (context) => context.local.notificationMemberDisabled, body: _named(['mess'], (local, values) => local.notificationMemberDisabledBody(values[0]))),
  'member.enabled': NotificationKind(icon: Icons.check_circle_outline_rounded, status: AppStatus.success, title: (context) => context.local.notificationMemberEnabled, body: _named(['mess'], (local, values) => local.notificationMemberEnabledBody(values[0]))),
  'season.created': NotificationKind(icon: Icons.event_repeat_rounded, status: AppStatus.info, title: (context) => context.local.notificationSeasonCreated, body: _named(['season', 'mess'], (local, values) => local.notificationSeasonCreatedBody(values[0], values[1]))),
  'season.ended': NotificationKind(icon: Icons.flag_outlined, status: AppStatus.warning, title: (context) => context.local.notificationSeasonEnded, body: _named(['season'], (local, values) => local.notificationSeasonEndedBody(values[0]))),
};

NotificationKind notificationKind(String type) => _kinds[type] ?? const NotificationKind(icon: Icons.notifications_outlined, status: AppStatus.info);
