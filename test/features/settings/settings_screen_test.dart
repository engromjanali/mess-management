import 'package:dio/dio.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/core/widgets/app_switch.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../notifications/notification_di.dart';
import 'package:mess_pilot/core/widgets/app_footer.dart';
import 'package:mess_pilot/features/splash/presentation/bloc/splash_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/localization/localization_bloc.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:mess_pilot/features/settings/presentation/screens/settings_screen.dart';
import 'package:mess_pilot/features/settings/presentation/widgets/language_selection_overlay.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';

class _ThemeBloc extends Bloc<ThemeEvent, ThemeState> implements ThemeBloc {
  _ThemeBloc() : super(const ThemeState.system());
}

class _LocaleBloc extends Bloc<LocalizationEvent, LocalizationState> implements LocalizationBloc {
  _LocaleBloc() : super(const LocalizationState.loaded(Locale('en')));
}

class _AuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  _AuthBloc() : super(const AuthState.initial());

  @override
  Future<void> refreshProfile() async {}
}

class _SplashBloc extends Bloc<SplashEvent, SplashState> implements SplashBloc {
  _SplashBloc() : super(const SplashState.loading());
}

void main() {
  testWidgets('Settings and language overlay fit narrow, large text and RTL layouts', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = _AuthBloc();
    addTearDown(auth.close);
    final theme = _ThemeBloc();
    final locale = _LocaleBloc();
    addTearDown(theme.close);
    addTearDown(locale.close);
    SharedPreferences.setMockInitialValues({});
    final dio = Dio()..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) => handler.resolve(Response(requestOptions: options, data: <String, dynamic>{'categories': [for (final key in ['notice', 'meal', 'money', 'poll', 'season']) {'key': key, 'enabled': true}]}))));
    registerNotifications(ApiClient(dio: dio, sharedPreferences: await SharedPreferences.getInstance()));
    addTearDown(getIt.reset);
    for (final language in ['en', 'bn', 'ar']) {
      for (final size in [const Size(320, 800), const Size(1440, 600), const Size(1440, 1600)]) {
        final width = size.width;
        tester.view.physicalSize = size;
        await tester.pumpWidget(MultiBlocProvider(providers: [
          BlocProvider<SplashBloc>(create: (_) => _SplashBloc()),
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<ThemeBloc>.value(value: theme),
          BlocProvider<LocalizationBloc>.value(value: locale),
        ], child: MaterialApp(
          theme: AppTheme.light,
          locale: Locale(language),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!),
          home: const SettingsScreen(),
        )));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$language $width settings');
        if (width == 1440) {
          expect(tester.getSize(find.byType(AppFooter)).width, width);
          final position = Scrollable.of(tester.element(find.byType(AppFooter))).position;
          position.jumpTo(position.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(tester.getRect(find.byType(AppFooter)).bottom, closeTo(size.height, 1));
          position.jumpTo(0);
          await tester.pumpAndSettle();
        }
        final local = AppLocalizations.of(tester.element(find.byType(SettingsScreen)));
        // The screen keeps its scroll position between sizes.
        await tester.ensureVisible(find.text(local.selectLanguage));
        await tester.pumpAndSettle();
        await tester.tap(find.text(local.selectLanguage));
        await tester.pumpAndSettle();
        expect(find.byType(LanguageSelectionOverlay), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        expect(tester.takeException(), isNull, reason: '$language $width overlay');
        Navigator.of(tester.element(find.byType(LanguageSelectionOverlay))).pop();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text(local.notificationSettings));
        await tester.pumpAndSettle();
        await tester.tap(find.text(local.notificationSettings));
        await tester.pumpAndSettle();
        expect(find.byType(AppSwitch), findsNWidgets(5), reason: '$language $width notification settings');
        expect(tester.takeException(), isNull, reason: '$language $width notification settings');
        await tester.tap(find.byType(CloseButton));
        await tester.pumpAndSettle();
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
