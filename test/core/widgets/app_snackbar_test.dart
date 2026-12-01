import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/errors/failures.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/widgets/app_snackbar_content.dart';
import 'package:mess_pilot/core/widgets/app_toast.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';

/// Toast distance below the top edge on desktop.
const _desktopTop = 100.0;

/// Toast distance from the right edge on desktop.
const _desktopRight = 16.0;

/// Toast distance above the bottom edge (or the keyboard) on phones and tablets.
const _mobileBottom = 90.0;

void main() {
  testWidgets('All toast states fit light, dark, mobile, desktop, RTL and a keyboard', (tester) async {
    const height = 800.0;
    const keyboard = 300.0;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final width in [320.0, 800.0, 1200.0, 1440.0]) {
      tester.view.physicalSize = Size(width, height);
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        for (final language in ['en', 'bn', 'ar']) {
          for (final status in SnackBarStatus.values) {
            late BuildContext screenContext;
            await tester.pumpWidget(MaterialApp(
              theme: theme,
              locale: Locale(language),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2), viewInsets: const EdgeInsets.only(bottom: keyboard)), child: child!),
              home: Scaffold(body: Builder(builder: (context) {
                screenContext = context;
                return const SizedBox.expand();
              })),
            ));
            final message = '${AppLocalizations.of(screenContext).actionNotAllowed} ${'long-message-' * 100}';
            switch (status) {
              case SnackBarStatus.error: screenContext.showErrorSnackBar(message);
              case SnackBarStatus.success: screenContext.showSuccessSnackBar(message);
              case SnackBarStatus.info: screenContext.showInfoSnackBar(message);
              case SnackBarStatus.alert: screenContext.showAlertSnackBar(message);
            }
            await tester.pumpAndSettle();
            final reason = '$width $language $status';
            expect(find.byType(AppToast), findsOneWidget, reason: reason);
            expect(find.byType(SnackBar), findsNothing, reason: reason);
            expect(find.byType(AppSnackbarContent), findsOneWidget, reason: reason);
            final rect = tester.getRect(find.byType(AppToast));
            if (width > ResponsiveHelper.tab) {
              expect(rect.top, closeTo(_desktopTop, 1), reason: reason);
              expect(rect.right, closeTo(width - _desktopRight, 1), reason: reason);
              expect(rect.width, lessThanOrEqualTo(480), reason: reason);
            } else {
              expect(rect.center.dx, closeTo(width / 2, 1), reason: reason);
              expect(rect.bottom, closeTo(height - keyboard - _mobileBottom, 1), reason: reason);
              expect(rect.top, greaterThanOrEqualTo(0), reason: reason);
              expect(rect.width, lessThanOrEqualTo(560), reason: reason);
            }
            expect(tester.takeException(), isNull, reason: reason);
            await tester.tap(find.byTooltip(MaterialLocalizations.of(screenContext).closeButtonTooltip));
            await tester.pumpAndSettle();
            expect(find.byType(AppToast), findsNothing, reason: reason);
            await tester.pumpWidget(const SizedBox.shrink());
          }
        }
      }
    }
  });

  testWidgets('A new error replaces the old toast and hides private details', (tester) async {
    late BuildContext screenContext;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Builder(builder: (context) {
        screenContext = context;
        return const SizedBox.expand();
      })),
    ));
    screenContext.showErrorSnackBar('First error');
    await tester.pumpAndSettle();
    screenContext.showErrorSnackBar(const ServerFailure(message: 'PRIVATE_SERVER_TRACE', statusCode: 500));
    await tester.pumpAndSettle();
    expect(find.byType(AppToast), findsOneWidget);
    expect(find.text('First error'), findsNothing);
    expect(find.text('PRIVATE_SERVER_TRACE'), findsNothing);
    expect(find.text(AppLocalizations.of(screenContext).serviceUnavailable), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Toast replaces previous messages, follows a resize and expires automatically', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    late BuildContext screenContext;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Builder(builder: (context) {
        screenContext = context;
        return const SizedBox.expand();
      })),
    ));
    screenContext.showInfoSnackBar('First message');
    await tester.pump();
    screenContext.showSuccessSnackBar('Latest message', duration: const Duration(seconds: 1));
    // The first frame builds the toast and starts its one-second timer; then
    // let the entry animation finish well inside that lifetime.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('First message'), findsNothing);
    expect(find.text('Latest message'), findsOneWidget);
    final desktop = tester.getRect(find.byType(AppToast));
    expect(desktop.top, closeTo(_desktopTop, 1));
    expect(desktop.right, closeTo(1440 - _desktopRight, 1));

    tester.view.physicalSize = const Size(800, 900);
    await tester.pump();
    final resized = tester.getRect(find.byType(AppToast));
    expect(resized.center.dx, closeTo(400, 1));
    expect(resized.bottom, closeTo(900 - _mobileBottom, 1));

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byType(AppToast), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
