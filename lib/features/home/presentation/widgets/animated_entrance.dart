import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Lightweight staggered entrance animation (fade + upward slide).
///
/// Wrap any widget with an increasing [delay] (commonly `index * 60ms`) to
/// produce a cascading reveal. Built on a single [AnimationController] so it is
/// cheap to use across a grid of cards. [delay] is capped at [maxDelay] so rows
/// deep in a long list never wait seconds (or hold a pending timer) to appear.
///
/// The reveal only plays while the surrounding list is at rest: the moment the
/// user starts scrolling, every pending or running entrance completes
/// instantly, so tiles at the scroll edges never flash blank space.
class AnimatedEntrance extends StatefulWidget {
  const AnimatedEntrance({required this.child, this.delay = Duration.zero, this.duration = const Duration(milliseconds: 450), this.offset = const Offset(0, 0.18), super.key});

  /// Longest stagger any item waits, however far down the list it is.
  static const Duration maxDelay = Duration(milliseconds: 240);

  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;

  @override
  State<AnimatedEntrance> createState() => _AnimatedEntranceState();
}

class _AnimatedEntranceState extends State<AnimatedEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration);

  late final Animation<double> _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  late final Animation<Offset> _slide = Tween<Offset>(begin: widget.offset, end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  Timer? _timer;

  ScrollPosition? _scrollPosition;
  bool _revealedInstantly = false;

  @override
  void initState() {
    super.initState();
    final delay = widget.delay > AnimatedEntrance.maxDelay ? AnimatedEntrance.maxDelay : widget.delay;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(delay, _controller.forward);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (identical(position, _scrollPosition)) return;
    _scrollPosition?.isScrollingNotifier.removeListener(_revealInstantly);
    _scrollPosition = position;
    position?.isScrollingNotifier.addListener(_revealInstantly);
    // Mounting mid-scroll (lazy list tiles) skips the entrance too.
    _revealInstantly();
  }

  /// Completes the entrance immediately: no pending timer, no fade, no slide.
  void _revealInstantly() {
    if (_revealedInstantly || !(_scrollPosition?.isScrollingNotifier.value ?? false)) return;
    _revealedInstantly = true;
    _timer?.cancel();
    _timer = null;
    _controller.stop();
    _controller.value = 1;
  }

  @override
  void dispose() {
    _scrollPosition?.isScrollingNotifier.removeListener(_revealInstantly);
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
