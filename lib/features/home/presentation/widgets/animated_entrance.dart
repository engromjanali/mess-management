import 'dart:async';

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:material_ui/material_ui.dart';

/// Lightweight staggered entrance animation (fade + upward slide).
///
/// Wrap any widget with an increasing [delay] (commonly `index * 60ms`) to
/// produce a cascading reveal. Built on a single [AnimationController] so it is
/// cheap to use across a grid of cards. [delay] is capped at [maxDelay] so rows
/// deep in a long list never wait seconds (or hold a pending timer) to appear.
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
    if (_revealedInstantly) return;
    // Lazy list tiles that come into the tree while the user is already
    // scrolling appear instantly — animating them would flash blank space at
    // the list's edges during the scroll. Only the initial, idle reveal
    // staggers.
    if (Scrollable.maybeOf(context)?.position.userScrollDirection != ScrollDirection.idle) {
      _revealedInstantly = true;
      _timer?.cancel();
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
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
