import 'package:flutter/foundation.dart';

/// Tells a list screen that is still alive (a bottom-navigation tab keeps its
/// data) to load again, because something sent the user there for new entries.
class SectionRefresh extends ChangeNotifier {
  static final instance = SectionRefresh();

  String? _route;

  /// The route asked to reload by the latest request; null means every screen.
  String? get route => _route;

  /// A screen that isn't built yet misses this, and loads fresh anyway.
  void request(String route) {
    _route = route;
    notifyListeners();
  }

  /// Everything on screen belongs to another season now.
  void requestAll() {
    _route = null;
    notifyListeners();
  }
}
