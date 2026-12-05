import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/core/notifications/section_refresh.dart';

/// Calls [onRefresh] when [SectionRefresh] asks for [route].
class RefreshOnRequest extends StatefulWidget {
  const RefreshOnRequest({required this.route, required this.onRefresh, required this.child, super.key});

  final String route;
  final void Function(BuildContext context) onRefresh;
  final Widget child;

  @override
  State<RefreshOnRequest> createState() => _RefreshOnRequestState();
}

class _RefreshOnRequestState extends State<RefreshOnRequest> {
  @override
  void initState() {
    super.initState();
    SectionRefresh.instance.addListener(_onRequest);
  }

  void _onRequest() {
    final route = SectionRefresh.instance.route;
    if (mounted && (route == null || route == widget.route)) widget.onRefresh(context);
  }

  @override
  void dispose() {
    SectionRefresh.instance.removeListener(_onRequest);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
