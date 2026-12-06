import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/widgets/app_back_handler.dart';
import 'package:mess_pilot/core/widgets/web_page_title_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_top_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';

/// Shared frame of the season summary screens: the desktop top bar and title
/// bar (or the phone `AppBar`), with [actions] shown in both layouts, and the
/// body, which can also be dragged with a mouse to pull it to refresh.
class SummaryScaffold extends StatelessWidget {
  const SummaryScaffold({required this.title, required this.leading, required this.body, this.actions = const [], super.key});

  final String title;
  final Widget leading;
  final List<Widget> actions;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final showWebAppBar = ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context);
    final scrolling = ScrollConfiguration.of(context);
    return AppBackHandler(
      child: Scaffold(
        backgroundColor: context.theme.scaffoldBackgroundColor,
        endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
        appBar: showWebAppBar ? null : AppBar(leading: leading, title: Text(title), actions: actions),
        body: Column(
          children: [
            if (showWebAppBar) ...[const DashboardTopBar(), WebPageTitleBar(title: title, actions: actions)],
            Expanded(child: ScrollConfiguration(behavior: scrolling.copyWith(dragDevices: {...scrolling.dragDevices, PointerDeviceKind.mouse}), child: body)),
          ],
        ),
      ),
    );
  }
}
