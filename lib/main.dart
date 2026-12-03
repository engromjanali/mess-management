import 'package:mess_pilot/core/notifications/notification_unread_service.dart';
import 'package:mess_pilot/core/helpers/notification_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mess_pilot/core/notifications/season_notification_service.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:mess_pilot/features/splash/presentation/bloc/splash_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/helpers/auth_helper.dart';
import 'package:mess_pilot/core/helpers/app_scroll_behavior.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/membership/data/membership_api_service.dart';
import 'package:mess_pilot/features/membership/presentation/bloc/membership_cubit.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/localization/localization_bloc.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:mess_pilot/features/splash/presentation/widgets/app_gate.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'en_US';

  usePathUrlStrategy();

  // Show pushed routes (context.push) in the browser URL, so every screen has its own address.
  GoRouter.optionURLReflectsImperativeAPIs = true;

  // Configure dependency injection
  await configureDependencies();
  await NotificationHelper.instance.initialize();
  SeasonNotificationService.instance = SeasonNotificationService(getIt<ApiClient>())..start();

  // Session expired or token rejected: send the user back to login.
  getIt<ApiClient>().onUnauthorized = () {
    NotificationUnreadService.instance.setUser(null);
    SeasonNotificationService.instance?.signOut();
    getIt<SharedPreferences>().remove('cached_user_profile');
    getIt<SharedPreferences>().remove('cached_membership_status');
    getIt<SharedPreferences>().remove('cached_home_dashboard');
    final path = router.routerDelegate.currentConfiguration.uri.path;
    const authRoutes = [AppRoutes.register, AppRoutes.forgotPassword];
    if (path == AppRoutes.getLoginRoute() || authRoutes.contains(path)) return;
    router.go(AppRoutes.getLoginRoute());
  };

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  FocusTraversalPolicy _focusTraversalPolicy = kIsWeb ? WidgetOrderTraversalPolicy() : ReadingOrderTraversalPolicy();
  String? _membershipUserId;

  @override
  void initState() {
    super.initState();
    NotificationHelper.instance.start();
    if (kIsWeb) {
      // Browser focus can arrive before the router overlay has a layout.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _focusTraversalPolicy = ReadingOrderTraversalPolicy());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => getIt<ThemeBloc>()..add(const ThemeEvent.loadThemeMode())),
        BlocProvider(create: (context) => getIt<LocalizationBloc>()..add(const LocalizationEvent.loadLocale())),
        BlocProvider(create: (context) => getIt<SplashBloc>()..add(const SplashEvent.getConfig())),
        BlocProvider(create: (context) {
          final authBloc = getIt<AuthBloc>();
          if (AuthHelper.isLogin()) authBloc.add(const AuthEvent.checkAuthStatus());
          return authBloc;
        }),
        BlocProvider(create: (context) => RoleCubit(context.read<AuthBloc>())),
        BlocProvider(create: (context) => MembershipCubit(MembershipApiService(getIt<ApiClient>()))),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          state.maybeWhen(
            authenticated: (user) {
              NotificationUnreadService.instance.setUser(user.id);
              SeasonNotificationService.instance?.setAuthenticated(true);
              if (_membershipUserId != user.id) {
                _membershipUserId = user.id;
                context.read<MembershipCubit>().load();
              }
            },
            unauthenticated: () {
              _membershipUserId = null;
              context.read<MembershipCubit>().reset();
              getIt<SharedPreferences>().remove('cached_user_profile');
              getIt<SharedPreferences>().remove('cached_home_dashboard');
              NotificationUnreadService.instance.setUser(null);
              SeasonNotificationService.instance?.signOut();
              // Safety net for every sign-out path: never stay on a signed-in screen.
              final path = router.routerDelegate.currentConfiguration.uri.path;
              if (appStartupComplete && !AppRoutes.isPublicRoute(path)) resetToLogin();
            },
            orElse: () {},
          );
        },
        child: BlocBuilder<LocalizationBloc, LocalizationState>(
        builder: (context, localeState) {
          return BlocBuilder<ThemeBloc, ThemeState>(
            builder: (context, themeState) {
              // Determine theme mode based on state value
              final themeMode = themeState.when(dark: (value) => ThemeMode.dark, light: (value) => ThemeMode.light, system: (value) => ThemeMode.system);

              return MaterialApp.router(
                debugShowCheckedModeBanner: false,
                scrollBehavior: const AppScrollBehavior(),
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: themeMode,
                locale: localeState.locale,
                routerConfig: appRouterConfig,
                builder: (context, child) => BlocListener<SplashBloc, SplashState>(
                  listener: (context, state) {
                    state.maybeWhen(
                      loaded: (config) => openBlockedAppRoute(context, config),
                      orElse: () {},
                    );
                  },
                  child: FocusTraversalGroup(
                    policy: _focusTraversalPolicy,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
              );
            },
          );
        },
      ),
      ),
    );
  }

  @override
  void dispose() {
    NotificationHelper.instance.dispose();
    SeasonNotificationService.instance?.dispose();
    super.dispose();
  }
}
