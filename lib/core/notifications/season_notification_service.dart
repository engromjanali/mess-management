import 'package:firebase_core/firebase_core.dart';
import 'package:mess_pilot/core/helpers/notification_helper.dart';
import 'dart:async';

import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What this browser allows. [unavailable]: not a browser, or web push isn't set
/// up; [unsupported]: this browser can't receive pushes.
enum WebPushStatus { unavailable, unsupported, off, on, blocked }

/// The browser allowed notifications but couldn't be registered for them.
class WebPushRegistrationException implements Exception {
  const WebPushRegistrationException(this.cause);

  final Object cause;

  /// Firebase's short code (`token-subscribe-failed`, …), safe to show.
  String get reason => cause is FirebaseException ? (cause as FirebaseException).code : '';
}

class SeasonNotificationService with WidgetsBindingObserver {
  static SeasonNotificationService? instance;
  final ApiClient _apiClient;
  final FirebaseMessaging? _firebaseMessaging;
  Timer? _retryTimer;
  int _retryDelay = 5;
  bool _disposed = false;
  bool _active = true;
  StreamSubscription<String>? _tokenSubscription;
  Future<void> _pending = Future<void>.value();
  bool _authenticated = false;
  Future<void>? _signingOut;
  final Set<String> _topics = {};

  final bool _web;
  final String _webKey;

  /// Why the last registration failed, null after one that worked.
  Object? _failure;

  SeasonNotificationService(this._apiClient, {FirebaseMessaging? messaging, bool isWeb = kIsWeb, this._webKey = AppConstants.webPushKey})
    : _firebaseMessaging = messaging,
      _web = isWeb;

  FirebaseMessaging get _messaging => _firebaseMessaging ?? FirebaseMessaging.instance;

  bool get _supported => _web
      ? _webKey.isNotEmpty && (_firebaseMessaging != null || Firebase.apps.isNotEmpty)
      : defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  Future<WebPushStatus> webPushStatus() async {
    if (!_web || !_supported) return WebPushStatus.unavailable;
    if (!await _messaging.isSupported()) return WebPushStatus.unsupported;
    final status = _webStatus(await _messaging.getNotificationSettings());
    // Allowed but not registered: offer to try again rather than claim it is on.
    return status == WebPushStatus.on && _failure != null ? WebPushStatus.off : status;
  }

  /// Asks the browser for permission and registers it. Call straight from a
  /// click: browsers ignore or refuse a request made on its own.
  Future<WebPushStatus> enableWebPush() async {
    if (!_web || !_supported) return WebPushStatus.unavailable;
    final status = _webStatus(await _messaging.requestPermission());
    if (status != WebPushStatus.on) return status;
    await sync();
    if (_failure case final failure?) throw WebPushRegistrationException(failure);
    return status;
  }

  WebPushStatus _webStatus(NotificationSettings settings) => switch (settings.authorizationStatus) {
    AuthorizationStatus.authorized || AuthorizationStatus.provisional => WebPushStatus.on,
    AuthorizationStatus.denied => WebPushStatus.blocked,
    _ => WebPushStatus.off,
  };

  // Keep registration tokens compatible with the Firebase Admin token API.
  // ignore: deprecated_member_use
  Future<String?> _token() => _messaging.getToken(vapidKey: _web ? _webKey : null);

  void start() {
    if (!_supported) return;
    WidgetsBinding.instance.addObserver(this);
    // Keep registration tokens compatible with the Firebase Admin token API.
    // ignore: deprecated_member_use
    _tokenSubscription = _messaging.onTokenRefresh.listen((_) => sync());
  }

  void setAuthenticated(bool authenticated) {
    _authenticated = authenticated;
    if (authenticated) {
      _signingOut = null;
      sync();
    }
  }

  Future<void> sync() {
    if (!_supported || !_authenticated || _disposed) return Future<void>.value();
    _retryTimer?.cancel();
    _pending = _pending.then((_) async {
      if (!_authenticated || _disposed) return;
      try {
        final messaging = _messaging;
        if (_web && !await messaging.isSupported()) return;
        // A browser is only asked from the button in notification settings.
        final permission = _web ? await messaging.getNotificationSettings() : await messaging.requestPermission();
        if (_web && permission.authorizationStatus == AuthorizationStatus.notDetermined) return;
        if (permission.authorizationStatus == AuthorizationStatus.denied) {
          await _removeDevice();
          return;
        }
        if (!_web && defaultTargetPlatform == TargetPlatform.iOS && await messaging.getAPNSToken() == null) {
          _scheduleRetry();
          return;
        }
        final token = await _token();
        if (!_authenticated || _disposed) return;
        if (token == null) {
          _scheduleRetry();
          return;
        }
        // The server validates membership and owns topic subscriptions, including
        // removal when a member is disabled while this app is closed.
        final response = await _apiClient.post<Map<String, dynamic>>(AppConstants.pushDeviceEndpoint, data: {'token': token}, options: Options(extra: {'sensitive': true}));
        if (!_authenticated || _disposed) return;
        final topics = response.data?['topics'];
        if (topics is! List || topics.any((topic) => topic is! String || !RegExp(r'^topic_(seasonId|messId)_[1-9][0-9]*$').hasMatch(topic))) {
          throw const FormatException('Invalid push topics response');
        }
        // Keep confirmed topics if registration or response validation fails.
        _topics
          ..clear()
          ..addAll(topics.cast<String>());
        _retryDelay = 5;
        _failure = null;
      } catch (error) {
        _failure = error;
        // The reason is for whoever is developing; release builds stay quiet about it.
        debugPrint(kDebugMode ? 'Push registration failed, retry scheduled: $error' : 'Season notification subscription unavailable; retry scheduled.');
        _scheduleRetry();
      }
    });
    return _pending;
  }

  void _scheduleRetry() {
    if (!_authenticated || _disposed || !_active || _retryTimer?.isActive == true) return;
    _retryTimer = Timer(Duration(seconds: _retryDelay), () => sync());
    _retryDelay = _retryDelay < 60 ? (_retryDelay * 2).clamp(5, 60) : 60;
  }

  Future<void> signOut() async {
    if (!_supported) return;
    _authenticated = false;
    try {
      await NotificationHelper.instance.clear();
    } catch (_) {
      debugPrint('Notice notification cleanup unavailable.');
    }
    _retryTimer?.cancel();
    _retryDelay = 5;
    if (_signingOut != null) return _signingOut;
    _pending = _pending.then((_) => _removeDevice());
    _signingOut = _pending;
    await _pending;
  }

  Future<void> _removeDevice() async {
    final messaging = _messaging;
    try {
      // Asking a browser for its token without permission would prompt for it.
      if (_web && (!await messaging.isSupported() || (await messaging.getNotificationSettings()).authorizationStatus != AuthorizationStatus.authorized)) return;
      final token = await _token();
      if (token != null) {
        await _apiClient.delete<void>(AppConstants.pushDeviceEndpoint, data: {'token': token}, options: Options(extra: {'sensitive': true}));
      }
    } catch (_) {
      debugPrint('Push device removal unavailable.');
    }
    try {
      for (final topic in _topics) {
        await messaging.unsubscribeFromTopic(topic);
      }
    } catch (_) {
      debugPrint('Local push subscription cleanup unavailable.');
    }
    try {
      // Invalidate the token even if topic removal failed during offline logout.
      // ignore: deprecated_member_use
      await messaging.deleteToken();
      _topics.clear();
    } catch (_) {
      debugPrint('Push token invalidation unavailable.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) {
      sync();
    } else {
      _retryTimer?.cancel();
    }
  }

  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _tokenSubscription?.cancel();
  }
}
