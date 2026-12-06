import 'package:mess_pilot/config/route/app_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Back button for top-level destinations.
///
/// Top-level screens are reached with `context.go(...)`, so there is usually
/// nothing on the navigation stack to pop. This pops when possible (e.g. when
/// the screen was pushed as a drill-down) and otherwise navigates home, so the
/// user is never stranded — on web, mobile or deep links.
class HomeBackButton extends StatelessWidget {
  const HomeBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    // The 40x40 visual keeps the hover circle compact inside the 56px bar;
    // the padded tap target keeps the touch area at the 48px minimum.
    return Center(
      child: IconButton(
        icon: const BackButtonIcon(),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
        style: IconButton.styleFrom(minimumSize: const Size(40, 40), maximumSize: const Size(40, 40), tapTargetSize: MaterialTapTargetSize.padded),
      ),
    );
  }
}
