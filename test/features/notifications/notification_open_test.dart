import 'dart:async';

import 'package:mess_pilot/core/notifications/notification_unread_service.dart';
import 'notification_di.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_entity.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/notification_kind.dart';
import 'package:mess_pilot/core/widgets/refresh_on_request.dart';
import 'package:mess_pilot/core/notifications/section_refresh.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/helpers/notification_helper.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/membership/data/membership_api_service.dart';
import 'package:mess_pilot/features/membership/presentation/bloc/membership_cubit.dart';
import 'package:mess_pilot/features/notice/domain/entities/notice_entity.dart';
import 'package:mess_pilot/features/notice/domain/repositories/notice_repository.dart';
import 'package:mess_pilot/features/notice/presentation/screens/notice_details_screen.dart';
import 'package:mess_pilot/features/notifications/presentation/screens/notification_screen.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  _AuthBloc() : super(const AuthState.initial());
  int refreshed = 0;

  @override
  Future<void> refreshProfile() async => refreshed++;
}

class _NoticeRepo implements NoticeRepository {
  @override
  Future<Result<NoticeEntity>> getNotice(String id) async => Result.success(data: NoticeEntity(id: id, title: 'Water cut', description: 'No water tomorrow', createdAt: DateTime(2026, 11, 2)));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _item = {'id': 9, 'type': 'notice.created', 'title': 'New Notice', 'description': 'Water cut', 'season_name': 'December', 'created_at': '2026-12-01T10:00:00Z', 'read': false};
const _otherSeason = {..._item, 'status': 'change_season', 'route': '/notices/5', 'season_id': 3, 'mess_id': 2, 'membership_id': 7, 'mess_name': 'Green Mess'};

void main() {
  late Map<String, dynamic> answer;
  late List<Object?> switches;
  late _AuthBloc auth;
  var switchFails = false;
  var listRequests = 0;
  var homeReloads = 0;

  Future<GoRouter> pump(WidgetTester tester, {String location = '/notifications'}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    switches = [];
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      if (options.path == AppConstants.switchMembershipEndpoint) {
        switches.add(options.data);
        if (switchFails) {
          handler.reject(DioException(requestOptions: options, type: DioExceptionType.badResponse, response: Response(requestOptions: options, statusCode: 404, data: {'detail': 'Membership not found.'})));
        } else {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: <String, dynamic>{}));
        }
        return;
      }
      if (options.method == 'GET' && options.path == AppConstants.notificationsEndpoint) listRequests++;
      if (options.path.startsWith(AppConstants.notificationsEndpoint)) {
        handler.resolve(Response(requestOptions: options, data: options.method == 'POST' ? answer : {'data': [Map<String, dynamic>.from(_item)], 'next': null}));
        return;
      }
      handler.reject(DioException(requestOptions: options, type: DioExceptionType.connectionError));
    }));
    final api = ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance());
    registerNotifications(api);
    getIt.registerSingleton<NoticeRepository>(_NoticeRepo());
    addTearDown(() => getIt.reset());
    auth = _AuthBloc();
    final router = GoRouter(initialLocation: location, routes: [
      GoRoute(path: '/', builder: (context, state) => RefreshOnRequest(route: '/', onRefresh: (_) => homeReloads++, child: const Scaffold(body: Text('home screen')))),
      for (final path in ['/meals/mine', '/deposits', '/funds', '/costs', '/meals/request', '/mess', '/mess/join/requests', '/season-summary', '/polls/4']) GoRoute(path: path, builder: (context, state) => Scaffold(body: Text('screen $path'))),
      GoRoute(path: '/notifications', builder: (context, state) => NotificationScreen(notificationId: int.tryParse(state.uri.queryParameters['notification_id'] ?? ''), openRequest: state.extra)),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MultiBlocProvider(providers: [
      BlocProvider<AuthBloc>.value(value: auth),
      BlocProvider(create: (_) => MembershipCubit(MembershipApiService(api))),
    ], child: MaterialApp.router(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, routerConfig: router)));
    await tester.pumpAndSettle();
    return router;
  }

  // Lets the toast's timer finish.
  Future<void> settleToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }

  setUp(() => switchFails = false);

  testWidgets('Another season: switches, says so, goes home and opens the destination', (tester) async {
    answer = _otherSeason;
    await pump(tester);
    expect(find.text('New notice'), findsOneWidget);
    await tester.tap(find.byType(Card));
    await tester.pumpAndSettle();
    expect(switches, [{'membership_id': 7, 'mess_id': 2, 'season_id': 3}]);
    expect(auth.refreshed, 1);
    expect(find.text('Now using Green Mess · December'), findsOneWidget);
    expect(find.text('home screen'), findsOneWidget);
    expect(find.byType(NotificationScreen), findsNothing);
    expect(find.byType(NoticeDetailsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await settleToast(tester);
  });

  testWidgets('Switching season reloads the screens that stay alive behind the list', (tester) async {
    answer = _otherSeason;
    // Home is underneath the list, as when the bell is tapped.
    final router = await pump(tester, location: '/');
    unawaited(router.push('/notifications'));
    await tester.pumpAndSettle();
    homeReloads = 0;
    await tester.tap(find.byType(Card));
    await tester.pumpAndSettle();
    expect(homeReloads, 1);
    expect(find.text('home screen'), findsOneWidget);
    await settleToast(tester);
  });

  testWidgets('A tapped push opens its notification without a tap in the list', (tester) async {
    answer = _otherSeason;
    await pump(tester, location: NotificationHelper.inboxRoute({'notification_id': '9', 'notification_type': 'notice.created'})!);
    expect(switches, hasLength(1));
    expect(find.byType(NoticeDetailsScreen), findsOneWidget);
    await settleToast(tester);
  });

  testWidgets('Current season: opens without switching', (tester) async {
    answer = {..._item, 'status': 'ready', 'route': '/notices/5'};
    await pump(tester);
    await tester.tap(find.byType(Card));
    await tester.pumpAndSettle();
    expect(switches, isEmpty);
    expect(find.byType(NoticeDetailsScreen), findsOneWidget);
    expect(find.byType(NotificationScreen), findsOneWidget);
  });

  testWidgets('A failed switch says why and stays on the list', (tester) async {
    answer = _otherSeason;
    switchFails = true;
    await pump(tester);
    await tester.tap(find.byType(Card));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Membership not found'), findsOneWidget);
    expect(find.byType(NotificationScreen), findsOneWidget);
    expect(find.byType(NoticeDetailsScreen), findsNothing);
    expect(auth.refreshed, 0);
    await settleToast(tester);
  });

  testWidgets('Unavailable shows the reason, and unlisted routes are not followed', (tester) async {
    for (final value in [
      {..._item, 'status': 'unavailable', 'reason': 'This notice is no longer available.'},
      {..._otherSeason, 'route': '/profile'},
    ]) {
      answer = value;
      await pump(tester);
      await tester.tap(find.byType(Card));
      await tester.pumpAndSettle();
      expect(find.textContaining(value['status'] == 'unavailable' ? 'no longer available' : 'current season'), findsOneWidget);
      expect(switches, isEmpty);
      expect(find.byType(NoticeDetailsScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await getIt.reset();
    }
  });

  testWidgets('Money and meal notifications lead to their screens, switching season first when needed', (tester) async {
    for (final (route, change) in [('/meals/mine', false), ('/deposits', true), ('/funds', false), ('/costs', true), ('/meals/request', true), ('/mess', false), ('/season-summary', true), ('/polls/4', false)]) {
      answer = change ? {..._otherSeason, 'route': route} : {..._item, 'status': 'ready', 'route': route};
      await pump(tester);
      await tester.tap(find.byType(Card));
      await tester.pumpAndSettle();
      expect(find.text('screen $route'), findsOneWidget, reason: route);
      expect(switches, hasLength(change ? 1 : 0), reason: route);
      expect(tester.takeException(), isNull, reason: route);
      await settleToast(tester);
      await tester.pumpWidget(const SizedBox());
      await getIt.reset();
    }
  });

  testWidgets('Every event type is shown in the app language from its params', (tester) async {
    const params = {'date': '2026-12-01', 'amount': '1,500.00', 'breakfast': '0', 'lunch': '1', 'dinner': '0.5', 'title': 'Friday menu', 'mess': 'Green Mess', 'season': 'December'};
    // The text of these names a poll, mess or season instead of a date.
    const named = {'poll.created': 'Friday menu', 'poll.closed': 'Friday menu', 'poll.cancelled': 'Friday menu', 'join.approved': 'Green Mess', 'join.rejected': 'Green Mess', 'role.acting_assigned': 'Green Mess', 'role.acting_removed': 'Green Mess', 'role.manager': 'Green Mess', 'member.disabled': 'Green Mess', 'member.enabled': 'Green Mess', 'season.created': 'December', 'season.ended': 'December'};
    final types = ['meal.added', 'meal.updated', 'meal.deleted', 'deposit.added', 'deposit.updated', 'deposit.deleted', 'fund.added', 'cost.added', 'cost.updated', 'cost.deleted', 'meal_request.opened', 'meal_request.closed', ...named.keys];
    for (final locale in AppLocalizations.supportedLocales) {
      await tester.pumpWidget(MaterialApp(key: ValueKey(locale), locale: locale, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: Builder(builder: (context) {
        for (final type in types) {
          final item = AppNotification(id: 1, type: type, title: 'server title', description: 'server text', params: params, createdAt: DateTime(2026), read: false);
          final kind = notificationKind(type);
          expect(kind.titleOf(context, item), isNot('server title'), reason: '$locale $type');
          expect(kind.bodyOf(context, item), contains(named[type] ?? '01 Dec 2026'), reason: '$locale $type');
          // Missing values fall back to the server's text.
          expect(kind.bodyOf(context, AppNotification(id: 2, type: type, title: 't', description: 'server text', createdAt: DateTime(2026), read: false)), 'server text', reason: type);
        }
        return const SizedBox();
      })));
    }
  });

  testWidgets('A rejected join request leads to the requests without switching season', (tester) async {
    answer = {..._item, 'type': 'join.rejected', 'status': 'ready', 'route': '/mess/join/requests', 'params': {'mess': 'Green Mess'}};
    await pump(tester);
    await tester.tap(find.byType(Card));
    await tester.pumpAndSettle();
    expect(find.text('screen /mess/join/requests'), findsOneWidget);
    expect(switches, isEmpty);
    expect(auth.refreshed, 1, reason: 'news about memberships reloads the user');
    expect(tester.takeException(), isNull);
  });

  testWidgets('A list that is still alive reloads when a notification sends the user to it', (tester) async {
    var deposits = 0;
    var costs = 0;
    await tester.pumpWidget(MaterialApp(home: RefreshOnRequest(route: '/deposits', onRefresh: (_) => deposits++, child: RefreshOnRequest(route: '/costs', onRefresh: (_) => costs++, child: const SizedBox()))));
    SectionRefresh.instance.request('/deposits');
    expect((deposits, costs), (1, 0));
    await tester.pumpWidget(const SizedBox());
    SectionRefresh.instance.request('/deposits');
    expect(deposits, 1);
  });

  testWidgets('Opened by a push there is a way back, and the same push opens again', (tester) async {
    answer = {..._item, 'status': 'ready', 'route': '/notices/5'};
    final router = await pump(tester, location: '/notifications?notification_id=9');
    expect(find.byType(NoticeDetailsScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(NoticeDetailsScreen))).pop();
    await tester.pumpAndSettle();

    router.go('/notifications?notification_id=9', extra: Object());
    await tester.pumpAndSettle();
    expect(find.byType(NoticeDetailsScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(NoticeDetailsScreen))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButtonIcon));
    await tester.pumpAndSettle();
    expect(find.text('home screen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A push arriving while the list is open reloads it, and any unread entry can be marked', (tester) async {
    answer = {..._item, 'status': 'ready', 'route': '/notices/5'};
    await pump(tester);
    final before = listRequests;
    SectionRefresh.instance.request('/notifications');
    await tester.pumpAndSettle();
    expect(listRequests, before + 1);

    NotificationUnreadService.instance.value = true;
    addTearDown(() => NotificationUnreadService.instance.value = false);
    await tester.tap(find.byType(Card));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(NoticeDetailsScreen))).pop();
    await tester.pumpAndSettle();
    // Everything loaded is read now; the dot says there is more.
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.done_all_rounded)).onPressed, isNotNull);
  });

  test('Pushes open the inbox on their notification, older ones on their notice', () {
    expect(NotificationHelper.inboxRoute({'notification_id': '9', 'type': 'notice', 'notice_id': '5'}), '/notifications?notification_id=9');
    expect(NotificationHelper.inboxRoute({'notification_id': '12', 'notification_type': 'deposit.added'}), '/notifications?notification_id=12');
    expect(NotificationHelper.inboxRoute({'type': 'notice', 'notice_id': '5'}), '/notifications?notice_id=5');
    for (final data in <Map<String, dynamic>>[{}, {'notification_id': '0'}, {'notification_id': '9&x=1'}, {'notification_id': 9}]) {
      expect(NotificationHelper.inboxRoute(data), isNull);
    }
  });
}
