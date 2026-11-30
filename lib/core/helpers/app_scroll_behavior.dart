import 'package:flutter/material.dart';

/// Clamping physics on every platform, so iOS/macOS never show the bouncing overscroll.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const ClampingScrollPhysics();
}
