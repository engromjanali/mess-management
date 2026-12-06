import 'package:material_ui/material_ui.dart';

import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/screen_matres_extensions.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/widgets/app_back_handler.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/core/widgets/home_back_button.dart';

import 'package:mess_pilot/features/home/presentation/widgets/dashboard_top_bar.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_admin_panel.dart';

class MealListScreen extends StatelessWidget {
  const MealListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final showWebAppBar = ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context);

    return AppBackHandler(
      child: Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
      appBar: showWebAppBar ? null : AppBar(leading: const HomeBackButton(), title: Text(context.local.uiMealList)),
      body: Column(
        children: [
          // Single fixed-type slot so crossing the responsive breakpoint never
          // remounts the content subtree (which would re-run its blocs).
          showWebAppBar ? const DashboardTopBar(active: DashboardSection.meals) : const SizedBox.shrink(),
          const Expanded(child: _MealListBody()),
        ],
      ),
      ),
    );
  }
}

class _MealListBody extends StatelessWidget {
  const _MealListBody();

  @override
  Widget build(BuildContext context) {
    return AppPageScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: PageLayout.sidePadding(context), vertical: Dimensions.paddingSizeLarge),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const MealAdminPanel(showViewAll: false),
                    SizedBox(height: context.bottomPadding),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
