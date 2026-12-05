import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/helpers/notification_helper.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/core/notifications/season_notification_service.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/web_push_tile.dart';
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

  Future<SeasonNotificationService> service(_Browser browser, {String key = 'public-key'}) async {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    final dio = Dio()..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls.add('${options.method} ${options.data}');
      handler.resolve(Response(requestOptions: options, statusCode: 200, data: <String, dynamic>{'topics': <String>[]}));
    }));
    final value = SeasonNotificationService(ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance()), messaging: browser, isWeb: true, webKey: key);
    addTearDown(value.dispose);
    return value;
  }

  test('A browser is never asked for permission on its own', () async {
    final browser = _Browser();
    final push = await service(browser);
    push.setAuthenticated(true);
    await push.sync();
    expect((browser.asked, browser.tokens, calls.length), (0, 0, 0));
    expect(await push.webPushStatus(), WebPushStatus.off);
  });

  test('Enabling asks, then registers the token made with the web push key', () async {
    final browser = _Browser();
    final push = await service(browser);
    push.setAuthenticated(true);
    await push.sync();
    expect(await push.enableWebPush(), WebPushStatus.on);
    expect(browser.asked, 1);
    expect(browser.keys.toSet(), {'public-key'});
    expect(calls.single, 'POST {token: browser-token}');
    await push.signOut();
    expect(calls.last, 'DELETE {token: browser-token}');
    expect(browser.deleted, isTrue);
  });

  test('Refused permission registers nothing, and signing out never prompts', () async {
    final browser = _Browser(answer: AuthorizationStatus.denied);
    final push = await service(browser);
    push.setAuthenticated(true);
    expect(await push.enableWebPush(), WebPushStatus.blocked);
    await push.signOut();
    expect((browser.tokens, calls.length), (0, 0));
  });

  test('Without a key or browser support there is no web push', () async {
    expect(await (await service(_Browser(), key: '')).webPushStatus(), WebPushStatus.unavailable);
    final unsupported = _Browser(supported: false);
    final push = await service(unsupported);
    push.setAuthenticated(true);
    await push.sync();
    expect(await push.webPushStatus(), WebPushStatus.unsupported);
    expect(unsupported.tokens, 0);
  });

  testWidgets('A browser that cannot be registered says why and offers to try again', (tester) async {
    final browser = _Browser()..tokenError = FirebaseException(plugin: 'firebase_messaging', code: 'token-subscribe-failed');
    // Built inside the test's clock, so the registration chain runs when pumped.
    final push = await service(browser);
    push.setAuthenticated(true);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: Scaffold(body: WebPushTile(service: push))));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('token-subscribe-failed'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(await push.webPushStatus(), WebPushStatus.off);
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
          home: Scaffold(body: WebPushTile(service: push))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$locale');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(browser.asked, 1);
      expect(find.byType(FilledButton), findsNothing);
      expect(tester.takeException(), isNull, reason: '$locale');
    }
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
