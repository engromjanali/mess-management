import 'package:firebase_core/firebase_core.dart';
import 'package:mess_pilot/core/helpers/notification_helper.dart';
import 'dart:async';

import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What this browser or phone allows. [unavailable]: no pushes on this platform,
/// or web push isn't set up; [unsupported]: this browser can't receive them.
enum PushStatus { unavailable, unsupported, off, on, blocked }

/// Notifications are allowed but this browser or phone couldn't be registered.
class PushRegistrationException implements Exception {
  const PushRegistrationException(this.cause);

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
  bool _askedOnLoad = false;

  /// Ticks when the request made on load has been answered.
  final permissionChanges = ValueNotifier<int>(0);

  SeasonNotificationService(this._apiClient, {FirebaseMessaging? messaging, bool isWeb = kIsWeb, this._webKey = AppConstants.webPushKey})
    : _firebaseMessaging = messaging,
      _web = isWeb;

  FirebaseMessaging get _messaging => _firebaseMessaging ?? FirebaseMessaging.instance;

  bool get _supported => _web
      ? _webKey.isNotEmpty && (_firebaseMessaging != null || Firebase.apps.isNotEmpty)
      : defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  bool get isWeb => _web;

  Future<PushStatus> pushStatus() async {
    if (!_supported) return PushStatus.unavailable;
    if (_web && !await _messaging.isSupported()) return PushStatus.unsupported;
    final status = _status(await _messaging.getNotificationSettings());
    // Allowed but not registered: offer to try again rather than claim it is on.
    return status == PushStatus.on && _failure != null ? PushStatus.off : status;
  }

  /// Asks for permission and registers this browser or phone. Call straight from
  /// a click: some browsers only show the request then.
  Future<PushStatus> enablePush() async {
    if (!_supported) return PushStatus.unavailable;
    final status = _status(await _messaging.requestPermission());
    if (status != PushStatus.on) return status;
    await sync();
    if (_failure case final failure?) throw PushRegistrationException(failure);
    return status;
  }

  PushStatus _status(NotificationSettings settings) => switch (settings.authorizationStatus) {
    AuthorizationStatus.authorized || AuthorizationStatus.provisional => PushStatus.on,
    AuthorizationStatus.denied => PushStatus.blocked,
    _ => PushStatus.off,
  };

  /// Asks a browser that hasn't answered yet, once per page load. Phones are
  /// asked by [sync]. Kept out of its queue: signing out must not wait for the
  /// answer.
  Future<void> _askOnLoad() async {
    if (!_web || !_supported || _askedOnLoad) return;
    _askedOnLoad = true;
    try {
      final messaging = _messaging;
      if (!await messaging.isSupported() || (await messaging.getNotificationSettings()).authorizationStatus != AuthorizationStatus.notDetermined) return;
      await messaging.requestPermission();
      await sync();
      if (!_disposed) permissionChanges.value++;
    } catch (error) {
      // Some browsers refuse a request without a click; settings still offers one.
      debugPrint(kDebugMode ? 'Notification request on load failed: $error' : 'Notification request on load unavailable.');
    }
  }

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
      _askOnLoad();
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
        // Browsers are asked by [_askOnLoad] and the settings button instead.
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
