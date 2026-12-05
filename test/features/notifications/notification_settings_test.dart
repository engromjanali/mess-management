import 'notification_di.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/core/widgets/app_switch.dart';
import 'package:mess_pilot/features/notifications/presentation/screens/notification_screen.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final muted = <String>{};
  final calls = <String>[];
  var fail = false;

  Map<String, dynamic> settings() => {'categories': [for (final key in ['notice', 'meal', 'money', 'poll', 'season', 'from_a_newer_server']) {'key': key, 'enabled': !muted.contains(key)}]};

  Future<void> pump(WidgetTester tester, {Size size = const Size(320, 640), Locale locale = const Locale('en')}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls.add('${options.method} ${options.path}');
      if (fail && options.method != 'GET') {
        handler.reject(DioException(requestOptions: options, type: DioExceptionType.badResponse, response: Response(requestOptions: options, statusCode: 400, data: {'detail': 'Saving is paused.'})));
        return;
      }
      Object data = {'data': [{'id': 1, 'title': 'T', 'description': 'D', 'created_at': '2026-12-01T10:00:00Z', 'read': false}], 'next': null};
      if (options.path == AppConstants.notificationSettingsEndpoint) {
        if (options.method == 'PATCH') {
          final body = options.data as Map;
          body['enabled'] == true ? muted.remove(body['category']) : muted.add(body['category'] as String);
        }
        data = settings();
      }
      handler.resolve(Response(requestOptions: options, data: data is Map<String, dynamic> ? data : Map<String, dynamic>.from(data as Map)));
    }));
    registerNotifications(ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance()));
    addTearDown(() => getIt.reset());
    await tester.pumpWidget(MaterialApp(key: ValueKey(locale), theme: AppTheme.light, locale: locale, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: const NotificationScreen()));
    await tester.pumpAndSettle();
  }

  setUp(() {
    muted.clear();
    calls.clear();
    fail = false;
  });

  testWidgets('Mark all read clears the unread entries and then has nothing to do', (tester) async {
    await pump(tester);
    final button = find.widgetWithIcon(IconButton, Icons.done_all_rounded);
    expect(tester.widget<IconButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(calls, contains('POST ${AppConstants.notificationsReadAllEndpoint}'));
    expect(tester.widget<IconButton>(button).onPressed, isNull);
  });

  testWidgets('Settings save each switch and fit narrow screens in every language', (tester) async {
    for (final locale in AppLocalizations.supportedLocales) {
      muted.clear();
      await pump(tester, locale: locale);
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      // The category this version doesn't know is left out.
      expect(find.byType(AppSwitch), findsNWidgets(5), reason: '$locale');
      await tester.ensureVisible(find.byType(Switch).at(2));
      await tester.tap(find.byType(Switch).at(2));
      await tester.pumpAndSettle();
      expect(muted, {'money'});
      expect(tester.widgetList<AppSwitch>(find.byType(AppSwitch)).elementAt(2).value, isFalse);
      expect(tester.takeException(), isNull, reason: '$locale');
      await tester.pumpWidget(const SizedBox());
      await getIt.reset();
    }
  });

  testWidgets('A switch that cannot be saved goes back and says why', (tester) async {
    await pump(tester, size: const Size(700, 800));
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    fail = true;
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Saving is paused'), findsOneWidget);
    expect(tester.widgetList<AppSwitch>(find.byType(AppSwitch)).first.value, isTrue);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });
}
