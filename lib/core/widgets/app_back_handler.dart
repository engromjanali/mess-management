import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';

/// The one back-button behavior for the whole app:
///
/// * on the home screen — the first press shows a "press again to exit"
///   toast; a second press within [_exitWindow] exits the app.
/// * on any other screen with nothing behind it — back goes to the home
///   screen first, so the app is only ever exited from home.
/// * screens that do have a back screen keep the normal pop.
///
/// Wrap a screen's [Scaffold] (or a navigation shell) in [AppBackHandler] to
/// give the phone back button this behavior; [AppBackHandler.handle] is the
/// same logic for the app's own back buttons. Skipped on web, where the
/// browser owns the back button.
class AppBackHandler extends StatelessWidget {
  const AppBackHandler({required this.child, super.key});

  final Widget child;

  /// How long after a first press a second one still exits.
  static const Duration _exitWindow = Duration(seconds: 2);
  static DateTime? _lastPressAt;

  /// Runs the central back logic for [context].
  static void handle(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    if (GoRouterState.of(context).uri.path != AppRoutes.home) {
      _lastPressAt = null;
      context.go(AppRoutes.home);
      return;
    }
    final now = DateTime.now();
    final last = _lastPressAt;
    _lastPressAt = now;
    if (last != null && now.difference(last) <= _exitWindow) {
      _lastPressAt = null;
      if (!kIsWeb) SystemNavigator.pop();
      return;
    }
    context.showInfoSnackBar(context.local.pressBackAgainToExit, duration: _exitWindow);
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return child;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        handle(context);
      },
      child: child,
    );
  }
}
