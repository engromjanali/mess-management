import 'dart:async';

import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/widgets/app_snackbar_content.dart';
import 'package:material_ui/material_ui.dart';

/// A message toast: on phones and tablets [_bottomOffset] above the bottom edge,
/// on desktop in the top-right corner, [_topOffset] below the top edge.
class AppToast extends StatefulWidget {
  const AppToast({required this.message, required this.icon, required this.color, required this.duration, required this.onDismiss, required this.onDispose, super.key});

  final String message;
  final IconData icon;
  final Color color;
  final Duration duration;
  final VoidCallback onDismiss;
  final VoidCallback onDispose;
  static OverlayEntry? _entry;

  /// Distance of the toast above the bottom edge on phones and tablets.
  static const double _bottomOffset = 90;

  /// Distance of the toast below the top edge on desktop.
  static const double _topOffset = 100;

  static void dismiss() {
    final entry = _entry;
    _entry = null;
    entry?.remove();
    entry?.dispose();
  }

  static void show(BuildContext context, {required String message, required IconData icon, required Color color, required Duration duration}) {
    dismiss();
    late final OverlayEntry entry;
    entry = OverlayEntry(builder: (context) => AppToast(
      message: message, icon: icon, color: color, duration: duration,
      onDismiss: () { if (identical(_entry, entry)) dismiss(); },
      onDispose: () { if (identical(_entry, entry)) _entry = null; },
    ));
    _entry = entry;
    // A push in an open tab has only the router overlay's own context, and
    // [Overlay.of] looks above the context it is given.
    final own = context is StatefulElement ? context.state : null;
    (own is OverlayState ? own : Overlay.of(context, rootOverlay: true)).insert(entry);
  }

  @override
  State<AppToast> createState() => _AppToastState();
}

class _AppToastState extends State<AppToast> with SingleTickerProviderStateMixin {
  late final Timer _timer;
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
  late final CurvedAnimation _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  late final Animation<double> _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onDismiss);
    _controller.forward();
  }

  @override
  void dispose() {
    _timer.cancel();
    _controller.dispose();
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final desktop = ResponsiveHelper.isDesktop(context);
    final width = (media.size.width - media.padding.horizontal - 32).clamp(0.0, desktop ? 480.0 : 560.0);
    return Positioned(
      top: desktop ? media.padding.top + AppToast._topOffset : null,
      bottom: desktop ? null : media.viewInsets.bottom + media.viewPadding.bottom + AppToast._bottomOffset,
      right: desktop ? media.padding.right + 16 : (media.size.width - width) / 2,
      width: width,
      child: SlideTransition(
        // Enters from above on desktop, from below otherwise.
        position: Tween<Offset>(begin: Offset(0, desktop ? -2.5 : 2.5), end: Offset.zero).animate(_curve),
        child: FadeTransition(
          opacity: _fade,
          child: Semantics(
            liveRegion: true,
            child: Material(
              color: context.customThemeColors.surfaceColor,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: context.customThemeColors.borderColor)),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: AppSnackbarContent(message: widget.message, icon: widget.icon, color: widget.color, onDismiss: widget.onDismiss),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
