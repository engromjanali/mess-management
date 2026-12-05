import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/core/helpers/notification_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('An open iPhone app vibrates for a push, but not for a silent one', () async {
    final calls = <String>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    const notification = RemoteNotification(title: 'Notice', body: 'Water off');

    await NotificationHelper.instance.show(const RemoteMessage(data: {'notification_id': '1', 'silent': 'true'}, notification: notification), signedIn: true);
    await NotificationHelper.instance.show(const RemoteMessage(data: {'notification_id': '2'}, notification: notification), signedIn: false);
    expect(calls, isEmpty);

    await NotificationHelper.instance.show(const RemoteMessage(data: {'notification_id': '3'}, notification: notification), signedIn: true);
    expect(calls, ['HapticFeedback.vibrate']);
  });
}
