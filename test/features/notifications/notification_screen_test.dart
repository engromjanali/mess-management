import 'dart:ui' show PointerDeviceKind;
import 'package:full_screen_bottom_sheet/full_screen_bottom_sheet.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/features/notice/domain/entities/notice_entity.dart';
import 'package:mess_pilot/features/notice/domain/repositories/notice_repository.dart';
import 'package:mess_pilot/features/notice/presentation/screens/notice_details_screen.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/widgets/app_dialog.dart';
import 'package:mess_pilot/core/widgets/app_footer.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/localization/localization_bloc.dart';
import 'package:mess_pilot/features/splash/presentation/bloc/splash_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/features/notifications/presentation/screens/notification_screen.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';

class _AuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  _AuthBloc() : super(const AuthState.initial());
  @override
  Future<void> refreshProfile() async {}
}

class _ThemeBloc extends Bloc<ThemeEvent, ThemeState> implements ThemeBloc {
  _ThemeBloc() : super(const ThemeState.light());
}

class _LocaleBloc extends Bloc<LocalizationEvent, LocalizationState> implements LocalizationBloc {
  _LocaleBloc() : super(const LocalizationState.initial(Locale('en')));
}

class _SplashBloc extends Bloc<SplashEvent, SplashState> implements SplashBloc {
  _SplashBloc() : super(const SplashState.loading());
}

class _NoticeRepo implements NoticeRepository {
  @override
  Future<Result<NoticeEntity>> getNotice(String id) async => Result.success(data: NoticeEntity(id: id, title: 'Water cut ' * 8, description: 'No water tomorrow. ' * 120, createdAt: DateTime(2026, 11, 2), pinned: true));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Notification details open as a sheet on phones and a dialog when wider', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    var status = 'ready';
    final item = {'id': 1, 'title': 'Water cut', 'description': 'No water tomorrow', 'season_name': 'Season one', 'created_at': '2026-10-25T10:00:00Z', 'read': false};
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      handler.resolve(Response(requestOptions: options, data: options.method == 'POST' ? {...item, 'status': status, 'route': '/notices/5'} : {'data': [Map<String, dynamic>.from(item)], 'next': null}));
    }));
    getIt.registerSingleton<ApiClient>(ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance()));
    getIt.registerSingleton<NoticeRepository>(_NoticeRepo());
    addTearDown(() => getIt.reset());
    for (final width in [320.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 640);
      for (final value in ['ready', 'change_season']) {
        status = value;
        for (final locale in ['en', 'bn', 'ar']) {
          final reason = '$width $value $locale';
          await tester.pumpWidget(MultiBlocProvider(key: ValueKey(reason), providers: [
            BlocProvider<AuthBloc>(create: (_) => _AuthBloc()),
            BlocProvider<ThemeBloc>(create: (_) => _ThemeBloc()),
            BlocProvider<LocalizationBloc>(create: (_) => _LocaleBloc()),
            BlocProvider<SplashBloc>(create: (_) => _SplashBloc()),
            BlocProvider<RoleCubit>(create: (context) => RoleCubit(context.read<AuthBloc>())),
          ], child: MaterialApp(
            theme: AppTheme.light,
            locale: Locale(locale),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(width < 400 ? 1.5 : 1)), child: child!),
            home: const NotificationScreen(),
          )));
          await tester.pumpAndSettle();
          tester.widget<InkWell>(find.descendant(of: find.byType(Card), matching: find.byType(InkWell)).first).onTap!();
          await tester.pumpAndSettle();
          expect(find.byType(BottomSheet), width <= ResponsiveHelper.mobile ? findsOneWidget : findsNothing, reason: reason);
          expect(find.byType(Dialog), width <= ResponsiveHelper.mobile ? findsNothing : findsOneWidget, reason: reason);
          expect(find.byType(NotificationScreen), findsOneWidget, reason: reason);
          expect(find.byType(NoticeDetailsScreen), value == 'ready' ? findsOneWidget : findsNothing, reason: reason);
          expect(find.byType(AppDialog), value == 'ready' ? findsNothing : findsOneWidget, reason: reason);
          expect(tester.takeException(), isNull, reason: reason);
          if (width <= ResponsiveHelper.mobile && value == 'ready') {
            // Dragged up, the sheet becomes a page with a back button.
            expect(find.byType(CloseButton), findsOneWidget, reason: reason);
            expect(find.byType(BackButton), findsNothing, reason: reason);
            // A timed drag reports the positions in between, as a finger does.
            await tester.timedDragFrom(tester.getCenter(find.byType(FullScreenBottomSheetBar)), const Offset(0, -400), const Duration(milliseconds: 300));
            await tester.pumpAndSettle();
            expect(find.byType(FullScreenBottomSheet), findsOneWidget, reason: reason);
            expect(tester.takeException(), isNull, reason: reason);
            await tester.tap(find.descendant(of: find.byType(FullScreenBottomSheet), matching: find.byType(BackButton)));
            await tester.pumpAndSettle();
            expect(find.byType(NoticeDetailsScreen), findsNothing, reason: reason);
          }
        }
      }
    }
  });

  testWidgets('Notification details expand on drag or wheel over the text, then scroll', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) => handler.resolve(Response(requestOptions: options, data: options.method == 'POST' ? {'status': 'ready', 'route': '/notices/5'} : {'data': [{'id': 1, 'title': 'Water cut', 'description': 'Short message', 'created_at': '2026-10-25T10:00:00Z', 'read': false}], 'next': null}))));
    getIt.registerSingleton<ApiClient>(ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance()));
    getIt.registerSingleton<NoticeRepository>(_NoticeRepo());
    addTearDown(() => getIt.reset());
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: const NotificationScreen()));
    await tester.pumpAndSettle();

    final bar = find.byType(FullScreenBottomSheetBar);
    final body = const Offset(195, 600);
    Future<void> open() async {
      await tester.tap(find.byType(Card));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(bar).dy, greaterThan(200));
    }

    Future<void> close() async {
      Navigator.of(tester.element(bar)).pop();
      await tester.pumpAndSettle();
    }

    for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
      await open();
      final drag = await tester.startGesture(body, kind: kind);
      for (var i = 0; i < 10; i++) {
        await drag.moveBy(const Offset(0, -40));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(bar).dy, 0, reason: '$kind');
      await close();
    }

    await open();
    final text = find.textContaining('No water tomorrow');
    final pointer = TestPointer(1, PointerDeviceKind.mouse)..hover(body);
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 100)));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, 0);
    final top = tester.getTopLeft(text).dy;
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 100)));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(text).dy, lessThan(top));
    expect(tester.takeException(), isNull);
    await close();

    // Wider: a dialog whose close button stays while the text scrolls.
    tester.view.physicalSize = const Size(700, 600);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Card));
    await tester.pumpAndSettle();
    final button = find.descendant(of: find.byType(Dialog), matching: find.byType(CloseButton));
    final before = tester.getTopLeft(button);
    final start = tester.getTopLeft(text).dy;
    final wheel = TestPointer(2, PointerDeviceKind.mouse)..hover(tester.getCenter(find.byType(Dialog)));
    await tester.sendEventToBinding(wheel.scroll(const Offset(0, 400)));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(text).dy, lessThan(start));
    expect(tester.getTopLeft(button), before);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Inbox and season warning fit narrow screens in every locale', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final dio = Dio();
    final title = List.filled(12, 'Notification title').join(' ');
    final description = List.filled(40, 'Notification description').join(' ');
    final item = {'id': 1, 'title': title, 'description': description, 'season_name': 'Season one', 'created_at': '2026-10-25T10:00:00Z', 'read': false};
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      handler.resolve(Response(requestOptions: options, data: options.method == 'POST' ? {...item, 'status': 'change_season'} : {'data': [Map<String, dynamic>.from(item)], 'next': null}));
    }));
    getIt.registerSingleton<ApiClient>(ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance()));
    addTearDown(() => getIt.reset());
    for (final locale in ['en', 'bn', 'ar']) {
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(locale),
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!),
        home: const NotificationScreen(),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(title), 180, scrollable: find.byType(Scrollable).first);
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull, reason: locale);
      await tester.ensureVisible(find.text(title));
      tester.widget<InkWell>(find.descendant(of: find.byType(Card), matching: find.byType(InkWell)).first).onTap!();
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsOneWidget);
      expect(find.text(description), findsNWidgets(2));
      expect(tester.takeException(), isNull, reason: locale);
    }
  });

  testWidgets('Notification grid uses one or two columns across screen sizes without overflow', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    var itemCount = 3;
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      handler.resolve(Response(requestOptions: options, data: {'data': List.generate(itemCount, (index) => {
        'id': index + 1, 'title': 'Notification $index', 'description': 'Short notification message',
        'season_name': 'Season one', 'created_at': '2026-10-25T10:00:00Z', 'read': false,
      }), 'next': null}));
    }));
    getIt.registerSingleton<ApiClient>(ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance()));
    addTearDown(() => getIt.reset());
    for (final width in [320.0, 700.0, 900.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 1000);
      for (final count in [0, 3, 25]) {
      itemCount = count;
      for (final locale in ['en', 'bn', 'ar']) {
        await tester.pumpWidget(MultiBlocProvider(key: ValueKey('$width-$count-$locale'), providers: [
          BlocProvider<AuthBloc>(create: (_) => _AuthBloc()),
          BlocProvider<ThemeBloc>(create: (_) => _ThemeBloc()),
          BlocProvider<LocalizationBloc>(create: (_) => _LocaleBloc()),
          BlocProvider<SplashBloc>(create: (_) => _SplashBloc()),
          BlocProvider<RoleCubit>(create: (context) => RoleCubit(context.read<AuthBloc>())),
        ], child: MaterialApp(
          theme: AppTheme.light,
          locale: Locale(locale),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const NotificationScreen(),
        )));
        await tester.pumpAndSettle();
        if (count > 0) {
        final first = tester.getRect(find.text('Notification 0'));
        final second = tester.getRect(find.text('Notification 1'));
        if (width > 850) {
          expect(second.top, first.top, reason: '$width $locale');
          expect(second.left, isNot(first.left));
        } else {
          expect(second.top, greaterThan(first.top), reason: '$width $locale');
          expect(second.left, first.left);
        }
        }
        if (width <= ResponsiveHelper.tab) {
          // The footer is desktop only (not phones or tablets).
          expect(find.byType(AppFooter), findsNothing);
        } else {
          final position = Scrollable.of(tester.element(find.byType(AppFooter))).position;
          // The body fills at least the screen, so the footer sits below the
          // fold and is revealed by scrolling.
          expect(position.maxScrollExtent, greaterThan(0));
          position.jumpTo(position.maxScrollExtent);
          await tester.pumpAndSettle();
          final footer = tester.getRect(find.byType(AppFooter));
          expect(footer.bottom, closeTo(1000, 1), reason: '$width $count $locale');
          expect(footer.left, 0);
          expect(footer.width, width);
        }
        final context = tester.element(find.byType(NotificationScreen));
        expect(find.text(AppLocalizations.of(context).notificationInboxTitle), findsNothing);
        expect(tester.takeException(), isNull, reason: '$width $locale');
      }
    }
    }
  });
}
