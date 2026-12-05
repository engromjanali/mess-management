import 'package:firebase_core/firebase_core.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/notifications/section_refresh.dart';
import 'package:mess_pilot/core/notifications/notification_unread_service.dart';
import 'dart:async';

import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/helpers/auth_helper.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationHelper {
  static final instance = NotificationHelper();
  final _plugin = FlutterLocalNotificationsPlugin();
  StreamSubscription<RemoteMessage>? _tapSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  String? _pendingRoute;
  bool _listening = false;
  bool _initialized = false;

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const _payloadPrefix = 'n:';

  /// The message a tapped local notification stands for, from its payload.
  RemoteMessage _message(String? payload) => RemoteMessage(data: payload != null && payload.startsWith(_payloadPrefix)
      ? {'notification_id': payload.substring(_payloadPrefix.length)}
      : {'type': 'notice', 'notice_id': payload});

  static final _positiveId = RegExp(r'^[1-9][0-9]*$');

  static String? _notificationId(Map<String, dynamic> data) {
    final id = data['notification_id'];
    return id is String && _positiveId.hasMatch(id) ? id : null;
  }

  static String? noticeNotificationRoute(Map<String, dynamic> data) {
    final id = data['notice_id'];
    if (data['type'] != 'notice' || id is! String || !RegExp(r'^[1-9][0-9]*$').hasMatch(id)) return null;
    return AppRoutes.getNoticeDetailsRoute(id);
  }

  /// The inbox address that opens a tapped push, or null when the push is not
  /// one of ours.
  static String? inboxRoute(Map<String, dynamic> data) {
    final notificationId = _notificationId(data);
    if (notificationId != null) return Uri(path: AppRoutes.notifications, queryParameters: {'notification_id': notificationId}).toString();
    // Sent by servers that don't name the notification.
    if (noticeNotificationRoute(data) == null) return null;
    return Uri(path: AppRoutes.notifications, queryParameters: {'notice_id': data['notice_id'] as String}).toString();
  }

  Future<void> initialize() async {
    if (kIsWeb || (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS)) return;
    try {
      final destination = await _initializeLocal();
      if (destination != null) initialDestination = destination;
    } catch (_) {
      debugPrint('Foreground notification initialization unavailable.');
    }
    try {
      // No `sound`: an open app shows the banner quietly.
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, badge: true);
      // FCM handles background display; this resolves a terminated-app tap.
      final message = await FirebaseMessaging.instance.getInitialMessage();
      if (message != null) initialDestination = inboxRoute(message.data) ?? initialDestination;
    } catch (_) {
      debugPrint('Initial notification unavailable.');
    }
  }

  void start() {
    if (kIsWeb) {
      // In a browser the service worker shows pushes and handles taps; only the
      // ones arriving while the tab is in front reach the app.
      if (_foregroundSubscription == null && Firebase.apps.isNotEmpty) _foregroundSubscription = FirebaseMessaging.onMessage.listen(showInTab);
      return;
    }
    if (_listening || kIsWeb || (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS)) return;
    _listening = true;
    _tapSubscription = FirebaseMessaging.onMessageOpenedApp.listen(_onTap);
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(show);
    router.routerDelegate.addListener(_openPendingNotification);
  }

  void _onTap(RemoteMessage message) {
    final destination = inboxRoute(message.data);
    if (destination == null) return;
    _pendingRoute = destination;
    _openPendingNotification();
  }

  void _openPendingNotification() {
    if (!_listening || _pendingRoute == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_listening || _pendingRoute == null) return;
      final path = router.routerDelegate.currentConfiguration.uri.path;
      if ([AppRoutes.getSplashRoute(), AppRoutes.maintenance, AppRoutes.updateRequired].contains(path)) return;
      final destination = _pendingRoute!;
      _pendingRoute = null;
      if (AuthHelper.isLogin()) {
        // A fresh value each time: the same address twice must still open.
        router.go(destination, extra: Object());
      } else {
        router.go(AppRoutes.loginRouteFor(destination));
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void dispose() {
    _listening = false;
    _tapSubscription?.cancel();
    _foregroundSubscription?.cancel();
    router.routerDelegate.removeListener(_openPendingNotification);
    _pendingRoute = null;
  }

  Future<String?> _initializeLocal() async {
    if (!_supported) return null;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notice_notification')),
      onDidReceiveNotificationResponse: (response) => _onTap(_message(response.payload)),
    );
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    // No sound while the app is open: it is already being looked at.
    await android?.createNotificationChannel(const AndroidNotificationChannel(openChannel, 'Notices', importance: Importance.high, playSound: false));
    // Replaced by [openChannel]: a channel's sound can't be changed once it exists.
    await android?.deleteNotificationChannel(channelId: _soundChannel);
    // The server sends silent pushes here, also while the app is closed.
    await android?.createNotificationChannel(const AndroidNotificationChannel(quietChannel, 'Shopping costs', importance: Importance.low, playSound: false, enableVibration: false));
    _initialized = true;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp == true ? inboxRoute(_message(launch?.notificationResponse?.payload).data) : null;
  }

  /// A push arriving while the web app is in front: refreshes what shows it and,
  /// unless it is silent, says it in the app.
  void showInTab(RemoteMessage message, {BuildContext? context, bool? signedIn}) {
    unawaited(NotificationUnreadService.instance.refresh());
    SectionRefresh.instance.request(AppRoutes.notifications);
    final notification = message.notification;
    if (!(signedIn ?? AuthHelper.isLogin()) || notification == null || message.data['silent'] == 'true' || inboxRoute(message.data) == null) return;
    final overlay = context ?? router.routerDelegate.navigatorKey.currentState?.overlay?.context;
    if (overlay != null && overlay.mounted) overlay.showInfoSnackBar([notification.title, notification.body].nonNulls.join(' · '));
  }

  static const openChannel = 'notices_open';
  static const quietChannel = 'quiet';
  static const _soundChannel = 'notices';

  /// How a push is shown while the app is open: a pop-up with vibration but no
  /// sound, or none of the three when the server marks it silent.
  static AndroidNotificationDetails androidDetails(Map<String, dynamic> data) => data['silent'] == 'true'
      ? const AndroidNotificationDetails(quietChannel, 'Shopping costs', icon: 'ic_notice_notification', importance: Importance.low, priority: Priority.low, playSound: false, enableVibration: false, silent: true)
      : const AndroidNotificationDetails(openChannel, 'Notices', icon: 'ic_notice_notification', importance: Importance.high, priority: Priority.high, playSound: false);

  Future<void> show(RemoteMessage message, {bool? signedIn}) async {
    unawaited(NotificationUnreadService.instance.refresh());
    SectionRefresh.instance.request(AppRoutes.notifications);
    final notification = message.notification;
    if (!(signedIn ?? AuthHelper.isLogin()) || notification == null || inboxRoute(message.data) == null) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // iOS shows the banner itself, and only vibrates along with a sound.
      if (message.data['silent'] != 'true') await HapticFeedback.vibrate();
      return;
    }
    if (!_supported || !_initialized) return;
    try {
      final notificationId = _notificationId(message.data);
      final payload = notificationId != null ? '$_payloadPrefix$notificationId' : message.data['notice_id'] as String;
      await _plugin.show(
        id: payload.hashCode & 0x7fffffff,
        title: notification.title,
        body: notification.body,
        notificationDetails: NotificationDetails(android: androidDetails(message.data)),
        payload: payload,
      );
    } catch (_) {
      debugPrint('Foreground notice notification unavailable.');
    }
  }

  Future<void> clear() async {
    if (_supported && _initialized) await _plugin.cancelAll();
  }
}
