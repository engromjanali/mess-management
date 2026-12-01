import 'dart:async';

import 'package:mess_pilot/config/theme/custom_theme_colors.dart';
import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';

// Manual Mock Bloc that behaves like a real Bloc but allows controlling state
class MockAuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  AuthEvent? lastEvent;

  MockAuthBloc() : super(const AuthState.initial()) {
    on<AuthEvent>((event, emit) { lastEvent = event; });
  }

  @override
  Future<void> refreshProfile() async {}
}

class LoadingMockAuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  LoadingMockAuthBloc() : super(const AuthState.loading()) {
    on<AuthEvent>((event, emit) {});
  }

  @override
  Future<void> refreshProfile() async {}
}

void main() {
  late MockAuthBloc mockAuthBloc;

  setUp(() {
    mockAuthBloc = MockAuthBloc();
  });

  tearDown(() {
    mockAuthBloc.close();
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppConstants.languages.map((e) => Locale(e.code)).toList(),
      locale: const Locale('en'),
      theme: ThemeData(
        extensions: [
          CustomThemeColors.light(),
        ],
      ),
      home: BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: const LoginScreen(),
      ),
    );
  }

  testWidgets('LoginScreen displays email and password fields and login button',
      (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.byType(TextFormField).first, findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
  });

  testWidgets('Enters text into email and password fields',
      (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextFormField).first, 'test@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'password123');

    expect(find.text('test@example.com'), findsOneWidget);
    expect(find.text('password123'), findsOneWidget);
  });

  testWidgets('Tapping login button adds LoginRequested event',
      (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextFormField).first, 'test@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'password123');

    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();
    
    expect(mockAuthBloc.lastEvent, const AuthEvent.loginRequested(email: 'test@example.com', password: 'password123'));
  });

  testWidgets('Shows CircularProgressIndicator when state is loading',
      (WidgetTester tester) async {
    final loadingBloc = LoadingMockAuthBloc();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppConstants.languages.map((e) => Locale(e.code)).toList(),
        locale: const Locale('en'),
        theme: ThemeData(
          extensions: [
            CustomThemeColors.light(),
          ],
        ),
        home: BlocProvider<AuthBloc>.value(
          value: loadingBloc,
          child: const LoginScreen(),
        ),
      ),
    );
    
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    
    unawaited(loadingBloc.close());
  });

  testWidgets('Shows Google sign-in on supported platforms',
      (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
