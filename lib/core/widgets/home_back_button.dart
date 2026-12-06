import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/core/widgets/app_back_handler.dart';

/// Back button for top-level destinations.
///
/// Runs the central [AppBackHandler.handle] behavior: it pops when possible
/// (e.g. when the screen was pushed as a drill-down), goes home when there is
/// nothing behind, and on the home screen asks for a second press to exit.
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
        onPressed: () => AppBackHandler.handle(context),
        style: IconButton.styleFrom(minimumSize: const Size(40, 40), maximumSize: const Size(40, 40), tapTargetSize: MaterialTapTargetSize.padded),
      ),
    );
  }
}
