import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/notifications/section_refresh.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/notification_details_sheet.dart';

/// A route a notification may lead to. Only the routes listed here are
/// followed, whatever the server sends.
class NotificationDestination {
  const NotificationDestination._(this.open);

  final Future<void> Function(BuildContext context) open;

  static final _notice = RegExp(r'^/notices/([1-9][0-9]*)$');

  /// Screens that list the entries a notification is about.
  static const _screens = {
    AppRoutes.home, AppRoutes.mealsMine, AppRoutes.mealsRequest, AppRoutes.deposits, AppRoutes.funds, AppRoutes.costs,
    AppRoutes.messDetails, AppRoutes.joinMessRequests, AppRoutes.seasonSummary,
  };

  static final _poll = RegExp(r'^/polls/[1-9][0-9]*$');

  static NotificationDestination? parse(String? route) {
    if (route == null) return null;
    if (_screens.contains(route)) {
      return NotificationDestination._((context) async {
        context.go(route);
        SectionRefresh.instance.request(route);
      });
    }
    // Pushed over the current screen, so Back returns to it.
    if (_poll.hasMatch(route)) return NotificationDestination._((context) => context.push(route));
    final noticeId = _notice.firstMatch(route)?.group(1);
    if (noticeId == null) return null;
    return NotificationDestination._((context) => showNotificationDetails(context, noticeId));
  }
}
