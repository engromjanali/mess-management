import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/helpers/notification_helper.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/core/notifications/season_notification_service.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/push_permission_tile.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Settings implements NotificationSettings {
  _Settings(this.authorizationStatus);

  @override
  final AuthorizationStatus authorizationStatus;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Browser implements FirebaseMessaging {
  _Browser({this.supported = true, this.answer = AuthorizationStatus.authorized});

  AuthorizationStatus status = AuthorizationStatus.notDetermined;
  final AuthorizationStatus answer;
  final bool supported;
  int asked = 0;
  int tokens = 0;
  final keys = <String?>[];
  bool deleted = false;
  Object? tokenError;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<NotificationSettings> getNotificationSettings() async => _Settings(status);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #requestPermission) {
      asked++;
      status = answer;
      return Future<NotificationSettings>.value(_Settings(status));
    }
    if (invocation.memberName == #getToken) {
      tokens++;
      keys.add(invocation.namedArguments[#vapidKey] as String?);
      if (tokenError != null) return Future<String?>.error(tokenError!);
      return Future<String?>.value('browser-token');
    }
    if (invocation.memberName == #deleteToken) {
      deleted = true;
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  late List<String> calls;

  Future<SeasonNotificationService> service(_Browser browser, {String key = 'public-key', bool web = true}) async {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    final dio = Dio()..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls.add('${options.method} ${options.data}');
      handler.resolve(Response(requestOptions: options, statusCode: 200, data: <String, dynamic>{'topics': <String>[]}));
    }));
    final value = SeasonNotificationService(ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance()), messaging: browser, isWeb: web, webKey: key);
    addTearDown(value.dispose);
    return value;
  }

  test('A signed-in browser is asked once on load and then registered', () async {
    final browser = _Browser();
    final push = await service(browser);
    expect(browser.asked, 0);
    push.setAuthenticated(true);
    push.setAuthenticated(true);
    await pumpEventQueue();
    expect(browser.asked, 1);
    expect(browser.keys.toSet(), {'public-key'});
    expect(calls.toSet(), {'POST {token: browser-token}'});
    expect(await push.pushStatus(), PushStatus.on);
    await push.signOut();
    expect(calls.last, 'DELETE {token: browser-token}');
    expect(browser.deleted, isTrue);
  });

  test('A browser that leaves the request unanswered is offered the button', () async {
    final browser = _Browser(answer: AuthorizationStatus.notDetermined);
    final push = await service(browser);
    push.setAuthenticated(true);
    await pumpEventQueue();
    expect((browser.asked, browser.tokens, calls.length), (1, 0, 0));
    expect(await push.pushStatus(), PushStatus.off);
    expect(await push.enablePush(), PushStatus.off);
    expect(browser.asked, 2);
  });

  test('Refused permission registers nothing, and signing out never prompts', () async {
    final browser = _Browser(answer: AuthorizationStatus.denied);
    final push = await service(browser);
    push.setAuthenticated(true);
    expect(await push.enablePush(), PushStatus.blocked);
    await pumpEventQueue();
    await push.signOut();
    expect((browser.tokens, calls.length), (0, 0));
  });

  test('Without a key or browser support there is no web push', () async {
    expect(await (await service(_Browser(), key: '')).pushStatus(), PushStatus.unavailable);
    final unsupported = _Browser(supported: false);
    final push = await service(unsupported);
    push.setAuthenticated(true);
    await push.sync();
    expect(await push.pushStatus(), PushStatus.unsupported);
    expect(unsupported.tokens, 0);
  });

  testWidgets('A browser that cannot be registered says why and offers to try again', (tester) async {
    // Unanswered on load, so the button is there to try with.
    final browser = _Browser()..tokenError = FirebaseException(plugin: 'firebase_messaging', code: 'token-subscribe-failed');
    // Built inside the test's clock, so the registration chain runs when pumped.
    final push = await service(browser);
    push.setAuthenticated(true);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: Scaffold(body: PushPermissionTile(service: push))));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('token-subscribe-failed'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(await push.pushStatus(), PushStatus.off);
    push.dispose();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('The enable button fits narrow screens in every language and turns web push on', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final locale in AppLocalizations.supportedLocales) {
      final browser = _Browser();
      final push = (await tester.runAsync(() => service(browser)))!;
      await tester.pumpWidget(MaterialApp(key: ValueKey(locale), theme: AppTheme.light, locale: locale, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
          home: Scaffold(body: PushPermissionTile(service: push))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$locale');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(browser.asked, 1);
      expect(find.byType(FilledButton), findsNothing);
      expect(tester.takeException(), isNull, reason: '$locale');
    }
  });

  testWidgets('A blocked browser is told how to allow notifications', (tester) async {
    final browser = _Browser()..status = AuthorizationStatus.denied;
    final push = (await tester.runAsync(() => service(browser)))!;
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: Scaffold(body: PushPermissionTile(service: push))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('How to allow'));
    await tester.pumpAndSettle();
    expect(find.textContaining('address bar'), findsOneWidget);
    expect(browser.asked, 0);
  });

  testWidgets('A phone that stays blocked is asked, then shown where to turn them on', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final phone = _Browser(answer: AuthorizationStatus.denied)..status = AuthorizationStatus.denied;
    final push = (await tester.runAsync(() => service(phone, web: false)))!;
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: Scaffold(body: PushPermissionTile(service: push))));
    await tester.pumpAndSettle();
    expect(find.text('Notifications are off for this app.'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(phone.asked, 1);
    expect(find.textContaining('phone settings'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('A push in an open tab shows with the router overlay context the app passes', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey: navigator, theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: const Scaffold()));
    NotificationHelper.instance.showInTab(const RemoteMessage(notification: RemoteNotification(title: 'Fund added', body: '900'), data: {'notification_id': '3'}), context: navigator.currentState!.overlay!.context, signedIn: true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('Fund added · 900'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('A push in an open tab is said in the app unless it is silent', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: Scaffold(body: Builder(builder: (value) {
      context = value;
      return const SizedBox();
    }))));
    NotificationHelper.instance.showInTab(const RemoteMessage(notification: RemoteNotification(title: 'Cost', body: 'quiet'), data: {'notification_id': '1', 'silent': 'true'}), context: context, signedIn: true);
    await tester.pump();
    expect(find.textContaining('quiet'), findsNothing);
    NotificationHelper.instance.showInTab(const RemoteMessage(notification: RemoteNotification(title: 'Deposit added', body: '500'), data: {'notification_id': '2'}), context: context, signedIn: true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Deposit added · 500'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });
}
