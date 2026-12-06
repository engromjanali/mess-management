import 'package:mess_pilot/features/notifications/presentation/screens/notification_screen.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/splash/presentation/screens/maintenance_screen.dart';
import 'package:mess_pilot/features/splash/presentation/screens/splash_screeen.dart';
import 'package:mess_pilot/features/splash/presentation/screens/update_required_screen.dart';
import 'package:mess_pilot/features/app_info/domain/entities/content_page_entity.dart';
import 'package:mess_pilot/features/app_info/presentation/screens/content_page_screen.dart';
import 'package:mess_pilot/features/app_info/presentation/screens/faq_screen.dart';
import 'package:mess_pilot/features/app_info/presentation/screens/support_screen.dart';
import 'package:mess_pilot/features/auth/presentation/screens/delete_account_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:mess_pilot/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:mess_pilot/features/auth/presentation/screens/login_screen.dart';
import 'package:mess_pilot/features/auth/presentation/screens/edit_profile_screen.dart';
import 'package:mess_pilot/features/auth/presentation/screens/profile_screen.dart';
import 'package:mess_pilot/features/auth/presentation/screens/register_screen.dart';
import 'package:mess_pilot/features/cost/presentation/screens/cost_screen.dart';
import 'package:mess_pilot/features/deposit/presentation/screens/deposit_screen.dart';
import 'package:mess_pilot/features/fund/presentation/screens/fund_screen.dart';
import 'package:mess_pilot/features/home/presentation/screens/home_screen.dart';
import 'package:mess_pilot/features/meal/presentation/screens/meal_entry_screen.dart';
import 'package:mess_pilot/features/meal/presentation/screens/meal_list_screen.dart';
import 'package:mess_pilot/features/meal/presentation/screens/meal_screen.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_request_entity.dart';
import 'package:mess_pilot/features/membership/presentation/screens/manage_membership_screen.dart';
import 'package:mess_pilot/features/membership/presentation/screens/join_mess_screen.dart';
import 'package:mess_pilot/features/membership/presentation/screens/mess_details_screen.dart';
import 'package:mess_pilot/features/membership/presentation/screens/edit_mess_screen.dart';
import 'package:mess_pilot/features/membership/presentation/screens/mess_leadership_screen.dart';
import 'package:mess_pilot/features/notice/presentation/screens/notice_screen.dart';
import 'package:mess_pilot/features/notice/presentation/screens/notice_details_screen.dart';
import 'package:mess_pilot/features/notice/domain/entities/notice_entity.dart';
import 'package:mess_pilot/features/opinion/presentation/screens/opinion_screen.dart';
import 'package:mess_pilot/features/poll/presentation/screens/poll_screen.dart';
import 'package:mess_pilot/features/poll/presentation/screens/poll_details_screen.dart';
import 'package:mess_pilot/features/feedback/presentation/screens/feedback_screen.dart';
import 'package:mess_pilot/features/season/presentation/screens/season_management_screen.dart';
import 'package:mess_pilot/features/season_summary/presentation/screens/season_member_summary_screen.dart';
import 'package:mess_pilot/features/season_summary/presentation/screens/season_summary_report_screen.dart';
import 'package:mess_pilot/features/season_summary/presentation/screens/season_summary_screen.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart' show SummarySection;
import 'package:mess_pilot/features/settings/presentation/screens/settings_screen.dart';
import 'package:mess_pilot/core/widgets/main_navigation_shell.dart';
import 'package:mess_pilot/core/helpers/auth_helper.dart';

/// App route constants
class AppRoutes {
  // Private constructor to prevent instantiation
  AppRoutes._();

  // Authentication routes
  static const String _splash = '/splash';
  static const String _login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // App gate (from the admin's app config)
  static const String maintenance = '/maintenance';
  static const String updateRequired = '/update-required';

  // Main routes
  static const String home = '/';
  static const String meals = '/meals';
  static const String mealsManage = '/meals/manage';
  static const String mealsAdd = '/meals/add';
  static const String mealsMine = '/meals/mine';
  static const String mealsRequest = '/meals/request';
  static const String mealsListTab = '/meals/all';
  static const String addMeal = '/meals/entry';
  static const String mealList = '/meals/list';
  static const String deposits = '/deposits';
  static const String depositBreakdown = '/deposits/breakdown';
  static const String addDeposit = '/deposits/add';
  static const String funds = '/funds';
  static const String addFund = '/funds/add';
  static const String costs = '/costs';
  static const String notifications = '/notifications';
  static const String notices = '/notices';
  static const String addNotice = '/notices/add';
  static const String noticeDetails = '/notices/:id';
  static String getNoticeDetailsRoute(String id) => '$notices/${Uri.encodeComponent(id)}';

  static const String opinions = '/opinions';
  static const String createOpinionPeriod = '/opinions/create';
  static const String polls = '/polls';
  static const String pollsOpen = '/polls/open';
  static const String pollsPast = '/polls/past';
  static const String createPoll = '/polls/create';
  static const String pollDetails = '/polls/:id';
  static String getPollDetailsRoute(String id) => '$polls/${Uri.encodeComponent(id)}';
  static const String feedback = '/feedback';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String deleteAccount = '/account/delete';
  static const String settings = '/settings';
  static const String privacyPolicy = '/privacy-policy';
  static const String termsAndConditions = '/terms-and-conditions';
  static const String faq = '/faq';
  static const String support = '/support';
  static const String manageMembership = '/membership/manage';
  static const String joinMess = '/mess/join';
  static const String joinMessInvites = '/mess/join/invites';
  static const String joinMessRequests = '/mess/join/requests';
  static const String createMess = '/mess/join/create';
  static const String messDetails = '/mess';
  static const String editMess = '/mess/edit';
  static const String messLeadership = '/mess/leadership';
  static const String seasons = '/seasons';
  static const String createSeason = '/seasons/create';
  static const String seasonSummary = '/season-summary';
  static const String seasonMemberSummary = '/season-summary/members/:id';
  static const String seasonReport = '/season-summary/report';
  static String seasonMemberSummaryFor(String memberId) => '$seasonSummary/members/${Uri.encodeComponent(memberId)}';

  /// The PDF preview. [memberId] is null for the signed-in user's own summary; [include] names the sections (`meals`, `deposits`, `costs`).
  static String seasonReportFor({String? memberId, Iterable<String> include = const []}) => Uri(path: seasonReport, queryParameters: {'member': ?memberId, 'include': include.join(',')}).toString();

  // Helper methods for parameterized routes
  static String getProfileRoute({required String userId}) => '$profile?userId=$userId';

  static String getSplashRoute() => _splash;

  static String getLoginRoute() => _login;

  /// Routes a signed-out visitor may open (sign-in flow, legal and help pages).
  static const List<String> publicRoutes = [_login, register, forgotPassword, privacyPolicy, termsAndConditions, faq, support];

  /// Public content a signed-out visitor may read without being sent to login.
  static const List<String> guestRoutes = [privacyPolicy, termsAndConditions, faq, support];

  /// Whether [location] is one of [publicRoutes].
  static bool isPublicRoute(String location) => _matchesRoute(location, publicRoutes);

  /// Whether [location] is legal / help content a signed-out visitor can read.
  static bool isGuestRoute(String location) => _matchesRoute(location, guestRoutes);

  static bool _matchesRoute(String location, List<String> routes) {
    final path = Uri.tryParse(linkLocation(location))?.path;
    return path != null && routes.contains(path);
  }

  static String getHomeRoute() => home;

  static String loginRouteFor(String destination) {
    final resolvedDestination = startupRoute(destination);
    if (resolvedDestination == home) return _login;
    return Uri(path: _login, queryParameters: {'redirect': resolvedDestination}).toString();
  }

  static String startupRoute(String destination) {
    var uri = Uri.parse(linkLocation(destination));
    if (uri.path == _login && uri.queryParameters['redirect'] != null) uri = Uri.parse(linkLocation(uri.queryParameters['redirect']!));
    const startupRoutes = [_splash, _login, register, forgotPassword, maintenance, updateRequired];
    if (startupRoutes.contains(uri.path)) return home;
    return uri.toString();
  }

  static String linkLocation(String destination) {
    var uri = Uri.tryParse(destination);
    if (uri == null) return home;
    try {
      Uri.decodeFull(uri.toString());
    } on FormatException {
      return home;
    }
    if (uri.hasScheme || uri.hasAuthority) {
      if (uri.scheme != 'https' || (uri.authority != 'messpilot.goraso.com' && uri.authority != 'messpilot.goraso.com:443')) return home;
      final location = uri.fragment.startsWith('/') ? uri.fragment : '${uri.path.isEmpty ? home : uri.path}${uri.hasQuery ? '?${uri.query}' : ''}${uri.hasFragment ? '#${uri.fragment}' : ''}';
      uri = Uri.tryParse(location);
    }
    if (uri == null || uri.hasScheme || uri.hasAuthority || !uri.path.startsWith('/') || uri.path.startsWith('//')) return home;
    return uri.toString();
  }
}

String initialDestination = _initialDestination();
bool appStartupComplete = false;

String _initialDestination() {
  if (kIsWeb) {
    final uri = Uri.base;
    if (uri.fragment.startsWith('/')) return uri.fragment;
    return uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
  }
  return PlatformDispatcher.instance.defaultRouteName;
}

String? appRouteRedirect(BuildContext context, GoRouterState state) {
  const blockedRoutes = [AppRoutes.maintenance, AppRoutes.updateRequired];
  final destination = AppRoutes.linkLocation(state.uri.toString());
  if (destination != state.uri.toString()) {
    final currentPath = GoRouter.of(context).routerDelegate.currentConfiguration.uri.path;
    final targetPath = Uri.parse(destination).path;
    if (targetPath == AppRoutes.getSplashRoute() || blockedRoutes.contains(targetPath)) return blockedRoutes.contains(currentPath) ? currentPath : AppRoutes.home;
    return destination;
  }
  final path = state.uri.path;
  if (path == AppRoutes.getSplashRoute() || blockedRoutes.contains(path)) {
    initialDestination = AppRoutes.startupRoute(initialDestination);
    appStartupComplete = false;
    return null;
  }
  if (!appStartupComplete) {
    initialDestination = AppRoutes.startupRoute(destination);
    final currentPath = GoRouter.of(context).routerDelegate.currentConfiguration.uri.path;
    return blockedRoutes.contains(currentPath) ? currentPath : AppRoutes.getSplashRoute();
  }
  if (!AppRoutes.isPublicRoute(path) && !AuthHelper.isLogin()) return AppRoutes.loginRouteFor(destination);
  return null;
}

/// Signs the user out of the UI: closes open dialogs, sheets and drawers, then
/// replaces the whole page stack (shell tabs and pushed screens) with the login
/// screen. Needs no widget context, so it is safe after the caller's widget is
/// gone (e.g. the desktop profile drawer).
void resetToLogin() {
  router.routerDelegate.navigatorKey.currentState?.popUntil((route) => route is! PopupRoute);
  router.go(AppRoutes.getLoginRoute());
}

RouterConfig<RouteMatchList> appRouterConfiguration(GoRouter routes) => RouterConfig<RouteMatchList>(
  routeInformationProvider: routes.routeInformationProvider,
  routeInformationParser: _AppRouteInformationParser(routes.routeInformationParser),
  routerDelegate: routes.routerDelegate,
  backButtonDispatcher: routes.backButtonDispatcher,
);

class _AppRouteInformationParser extends RouteInformationParser<RouteMatchList> {
  _AppRouteInformationParser(this._delegate);

  final RouteInformationParser<RouteMatchList> _delegate;

  @override
  Future<RouteMatchList> parseRouteInformationWithDependencies(RouteInformation routeInformation, BuildContext context) {
    try {
      Uri.decodeFull(routeInformation.uri.toString());
    } on FormatException {
      routeInformation = RouteInformation(uri: Uri(path: AppRoutes.home));
    }
    return _delegate.parseRouteInformationWithDependencies(routeInformation, context);
  }

  @override
  RouteInformation? restoreRouteInformation(RouteMatchList configuration) => _delegate.restoreRouteInformation(configuration);
}

/// Router configuration using go_router
final router = GoRouter(
  initialLocation: AppRoutes._splash,
  overridePlatformDefaultLocation: true,
  redirect: appRouteRedirect,
  // On web, route focus before the first layout triggers view focus traversal on an unlaid Overlay.
  requestFocus: !kIsWeb,
  routes: [
    GoRoute(path: AppRoutes._splash, name: 'splash', builder: (context, state) => const SplashScreen()),

    // App gate: maintenance mode / forced update
    GoRoute(path: AppRoutes.maintenance, name: 'maintenance', builder: (context, state) => const MaintenanceScreen()),
    GoRoute(path: AppRoutes.updateRequired, name: 'updateRequired', builder: (context, state) => const UpdateRequiredScreen()),

    // Authentication routes
    GoRoute(path: AppRoutes._login, name: 'login', builder: (context, state) => const LoginScreen()),

    GoRoute(path: AppRoutes.register, name: 'register', builder: (context, state) => const RegisterScreen()),

    GoRoute(path: AppRoutes.forgotPassword, name: 'forgotPassword', builder: (context, state) => const ForgotPasswordScreen()),

    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MainNavigationShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: AppRoutes.home, name: 'home', builder: (context, state) => const HomeScreen())]),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.meals,
              name: 'meals',
              redirect: (context, state) => AppRoutes.mealsManage,
            ),
            GoRoute(path: AppRoutes.mealsManage, name: 'mealsManage', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('meals-page'), child: MealScreen(initialTab: 'manage'))),
            GoRoute(path: AppRoutes.mealsAdd, name: 'mealsAdd', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('meals-page'), child: MealScreen(initialTab: 'add'))),
            GoRoute(path: AppRoutes.mealsMine, name: 'mealsMine', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('meals-page'), child: MealScreen(initialTab: 'mine'))),
            GoRoute(path: AppRoutes.mealsRequest, name: 'mealsRequest', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('meals-page'), child: MealScreen(initialTab: 'request'))),
            GoRoute(path: AppRoutes.mealsListTab, name: 'mealsListTab', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('meals-page'), child: MealScreen(initialTab: 'list'))),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: AppRoutes.deposits, name: 'deposits', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('deposits-page'), child: DepositScreen())),
            GoRoute(
              path: AppRoutes.depositBreakdown,
              name: 'depositBreakdown',
              pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('deposits-page'), child: DepositScreen(tab: DepositTab.breakdown)),
            ),
            GoRoute(
              path: AppRoutes.addDeposit,
              name: 'addDeposit',
              pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('deposits-page'), child: DepositScreen(tab: DepositTab.add)),
            ),
          ],
        ),
        StatefulShellBranch(routes: [GoRoute(path: AppRoutes.costs, name: 'costs', builder: (context, state) => const CostScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: AppRoutes.profile, name: 'profile', builder: (context, state) => const ProfileScreen())]),
      ],
    ),

    // Manager / acting manager: add meal for all members
    GoRoute(
      path: AppRoutes.addMeal,
      name: 'addMeal',
      builder: (context, state) {
        final prefill = state.extra is MealRequestApplyDraft ? state.extra as MealRequestApplyDraft : null;
        return MealEntryScreen(initialDate: prefill?.date, requestPrefill: prefill);
      },
    ),

    GoRoute(path: AppRoutes.mealList, name: 'mealList', builder: (context, state) => const MealListScreen()),

    // Fund route (role-aware: managers manage, members view the list)
    GoRoute(path: AppRoutes.addFund, name: 'addFund', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('funds-page'), child: FundScreen(showAddTab: true))),
    GoRoute(path: AppRoutes.funds, name: 'funds', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('funds-page'), child: FundScreen())),

    GoRoute(path: AppRoutes.notifications, name: 'notifications', builder: (context, state) => NotificationScreen(noticeId: state.uri.queryParameters['notice_id'], notificationId: int.tryParse(state.uri.queryParameters['notification_id'] ?? ''), openRequest: state.extra)),

    // Notice route (role-aware: managers manage, members view the list)
    GoRoute(path: AppRoutes.addNotice, name: 'addNotice', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('notices-page'), child: NoticeScreen(showAddTab: true))),
    GoRoute(path: AppRoutes.notices, name: 'notices', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('notices-page'), child: NoticeScreen()), routes: [
      GoRoute(path: ':id', name: 'noticeDetails', builder: (context, state) => NoticeDetailsScreen(noticeId: state.pathParameters['id'], notice: state.extra is NoticeEntity ? state.extra as NoticeEntity : null)),
    ]),

    GoRoute(path: AppRoutes.polls, name: 'polls', redirect: (context, state) => state.uri.path == AppRoutes.polls ? AppRoutes.pollsOpen : null, routes: [
      GoRoute(path: 'open', name: 'pollsOpen', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('polls-page'), child: PollScreen())),
      GoRoute(path: 'past', name: 'pollsPast', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('polls-page'), child: PollScreen(tab: PollPageTab.past))),
      GoRoute(path: 'create', name: 'createPoll', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('polls-page'), child: PollScreen(tab: PollPageTab.create))),
      GoRoute(path: ':id', name: 'pollDetails', builder: (context, state) => PollDetailsScreen(pollId: state.pathParameters['id']!)),
    ]),

    GoRoute(path: AppRoutes.opinions, name: 'opinions', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('opinions-page'), child: OpinionScreen())),
    GoRoute(path: AppRoutes.createOpinionPeriod, name: 'createOpinionPeriod', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('opinions-page'), child: OpinionScreen(showCreateTab: true))),
    GoRoute(path: AppRoutes.feedback, name: 'feedback', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('feedback-page'), child: FeedbackScreen())),

    // Profile route
    GoRoute(path: AppRoutes.editProfile, name: 'editProfile', builder: (context, state) => const EditProfileScreen()),
    GoRoute(path: AppRoutes.deleteAccount, name: 'deleteAccount', builder: (context, state) => const DeleteAccountScreen()),

    // Settings route
    GoRoute(path: AppRoutes.settings, name: 'settings', builder: (context, state) => const SettingsScreen()),

    // App info (content from Django admin)
    GoRoute(path: AppRoutes.privacyPolicy, name: 'privacyPolicy', builder: (context, state) => const ContentPageScreen(kind: ContentKind.privacyPolicy)),
    GoRoute(path: AppRoutes.termsAndConditions, name: 'termsAndConditions', builder: (context, state) => const ContentPageScreen(kind: ContentKind.termsAndConditions)),
    GoRoute(path: AppRoutes.faq, name: 'faq', builder: (context, state) => const FaqScreen()),
    GoRoute(path: AppRoutes.support, name: 'support', builder: (context, state) => const SupportScreen()),

    GoRoute(path: AppRoutes.manageMembership, name: 'manageMembership', builder: (context, state) => const ManageMembershipScreen()),

    GoRoute(path: AppRoutes.joinMess, name: 'joinMess', builder: (context, state) => const JoinMessScreen()),

    GoRoute(path: AppRoutes.joinMessInvites, name: 'joinMessInvites', builder: (context, state) => const JoinMessScreen()),

    GoRoute(path: AppRoutes.joinMessRequests, name: 'joinMessRequests', builder: (context, state) => const JoinMessScreen()),

    GoRoute(path: AppRoutes.createMess, name: 'createMess', builder: (context, state) => const JoinMessScreen()),

    GoRoute(path: AppRoutes.messDetails, name: 'messDetails', builder: (context, state) => const MessDetailsScreen()),

    GoRoute(path: AppRoutes.editMess, name: 'editMess', builder: (context, state) => const EditMessScreen()),

    GoRoute(path: AppRoutes.messLeadership, name: 'messLeadership', builder: (context, state) => const MessLeadershipScreen()),

    // Season management (manager / acting manager: start, end, delete seasons)
    GoRoute(path: AppRoutes.seasons, name: 'seasons', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('seasons-page'), child: SeasonManagementScreen())),
    GoRoute(path: AppRoutes.createSeason, name: 'createSeason', pageBuilder: (context, state) => const NoTransitionPage(key: ValueKey('seasons-page'), child: SeasonManagementScreen(showCreateTab: true))),
    // Season summary (the signed-in user's totals and records for the current season)
    GoRoute(path: AppRoutes.seasonSummary, name: 'seasonSummary', builder: (context, state) => const SeasonSummaryScreen()),
    GoRoute(path: AppRoutes.seasonMemberSummary, name: 'seasonMemberSummary', builder: (context, state) => SeasonMemberSummaryScreen(memberId: state.pathParameters['id']!)),
    GoRoute(
      path: AppRoutes.seasonReport,
      name: 'seasonReport',
      builder: (context, state) => SeasonSummaryReportScreen(
        memberId: state.uri.queryParameters['member'],
        sections: {for (final name in (state.uri.queryParameters['include'] ?? '').split(',')) ...SummarySection.values.where((section) => section.name == name)},
      ),
    ),

    // Add more routes as your app grows
  ],

  // Error handling
  errorBuilder: (context, state) => Scaffold(body: Center(child: Text(context.local.uiPageNotFound(state.matchedLocation)))),
);

final appRouterConfig = appRouterConfiguration(router);
