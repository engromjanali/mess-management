import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/notifications/notification_unread_service.dart';
import 'package:mess_pilot/core/widgets/home_back_button.dart';
import 'package:mess_pilot/core/widgets/refresh_on_request.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/notification_card.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_entity.dart';
import 'package:mess_pilot/features/notifications/presentation/bloc/notification_inbox_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/errors/user_error_message.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/widgets/app_back_handler.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/core/widgets/web_page_title_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_top_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/features/notifications/presentation/bloc/notification_inbox_cubit.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/open_notification.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/notification_settings_sheet.dart';
import 'package:material_ui/material_ui.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({this.noticeId, this.notificationId, this.openRequest, super.key});

  /// Opens the newest notification of this notice (links from older servers).
  final String? noticeId;

  /// Opens this notification, as after tapping a push.
  final int? notificationId;

  /// Differs for each tap of a push, so tapping the same one again opens it again.
  final Object? openRequest;

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  late final _cubit = getIt<NotificationInboxCubit>(param1: widget.noticeId);
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(NotificationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another push tapped while the list is already showing.
    final id = widget.notificationId;
    if (id != null && (id != oldWidget.notificationId || widget.openRequest != oldWidget.openRequest)) _open(id);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _start() async {
    final id = widget.notificationId;
    final loading = _cubit.load();
    if (id != null) {
      // Straight to it; it needn't be on the first page.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(id);
      });
      return;
    }
    await loading;
    final items = _cubit.state.items;
    if (mounted && widget.noticeId != null && items.isNotEmpty) await _open(items.first.id);
  }

  Future<void> _open(int id) async {
    try {
      await _cubit.open(id, (result, showing) async {
        if (mounted) await openNotificationResult(context, result, showing: showing);
      });
    } catch (error) {
      if (mounted) context.showErrorSnackBar(error);
    }
  }

  Future<void> _markAllRead() async {
    setState(() => _markingAll = true);
    try {
      await _cubit.markAllRead();
    } catch (error) {
      if (mounted) context.showErrorSnackBar(error);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  List<Widget> _actions(BuildContext context) => [
    BlocBuilder<NotificationInboxCubit, NotificationInboxState>(
      bloc: _cubit,
      // The unread dot also counts entries on pages that aren't loaded yet.
      builder: (context, state) => ValueListenableBuilder<bool>(
        valueListenable: NotificationUnreadService.instance,
        builder: (context, unread, _) => IconButton(
          tooltip: context.local.notificationMarkAllRead,
          icon: const Icon(Icons.done_all_rounded),
          onPressed: !_markingAll && (unread || state.items.any((item) => !item.read)) ? _markAllRead : null,
        ),
      ),
    ),
    IconButton(tooltip: context.local.notificationSettings, icon: const Icon(Icons.tune_rounded), onPressed: () => showNotificationSettings(context)),
  ];

  Widget _card(AppNotification item, int? openingId) => NotificationCard(notification: item, opening: openingId == item.id, onTap: openingId == null ? () => _open(item.id) : null);

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final showWebAppBar = ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context);
    final columns = showWebAppBar ? 2 : 1;
    final content = BlocBuilder<NotificationInboxCubit, NotificationInboxState>(bloc: _cubit, builder: (context, state) => RefreshIndicator(onRefresh: _cubit.load, child: AppPageScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: PageLayout.sidePadding(context), vertical: 20),
        maxWidth: PageLayout.contentMaxWidth,
        children: [
          for (var row = 0; row < (state.items.length + columns - 1) ~/ columns; row++) Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (var column = 0; column < columns; column++) ...[
                  if (column > 0) const SizedBox(width: 16),
                  Expanded(child: row * columns + column < state.items.length ? _card(state.items[row * columns + column], state.openingId) : const SizedBox.shrink()),
                ],
              ]),
            ),
          if (state.items.isEmpty && !state.loading && state.failure == null) Padding(padding: const EdgeInsets.symmetric(vertical: 56), child: Column(children: [Icon(Icons.mark_email_read_outlined, size: 56, color: colors.primary), const SizedBox(height: 16), Text(context.local.notificationEmpty, textAlign: TextAlign.center)])),
          if (state.loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
          if (state.failure != null) Column(children: [Text(userErrorMessage(state.failure!, context.local), textAlign: TextAlign.center), TextButton(onPressed: () => _cubit.load(more: state.items.isNotEmpty), child: Text(context.local.tryAgain))]),
          if (!state.loading && state.failure == null && state.next != null) TextButton(onPressed: () => _cubit.load(more: true), child: Text(context.local.notificationLoadMore)),
        ],
      )));
    return AppBackHandler(
      child: Scaffold(
      // A tapped push opens this screen with nothing behind it.
      appBar: showWebAppBar ? null : AppBar(leading: const HomeBackButton(), title: Text(context.local.uiNotifications), actions: _actions(context)),
      endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
      body: Column(
        children: [
          // Single fixed-type slot so crossing the responsive breakpoint never
          // remounts the content subtree (scroll state).
          showWebAppBar
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DashboardTopBar(),
                    WebPageTitleBar(title: context.local.uiNotifications, actions: _actions(context)),
                  ],
                )
              : const SizedBox.shrink(),
          // A push that arrives while the list is showing reloads it.
          Expanded(child: RefreshOnRequest(route: AppRoutes.notifications, onRefresh: (_) => _cubit.load(), child: content)),
        ],
      ),
      ),
    );
  }
}
