import 'package:mess_pilot/features/settings/domain/entities/language_model.dart';
import 'package:flutter/foundation.dart';

/// Application-level constants
class AppConstants {
  AppConstants._();

  // App info
  static const String appName = 'Mess Pilot';
  static const String appVersion = '1.0.0';

  // static const String baseUrl = 'https://mm-backend-kappa.vercel.app';

  static String get baseUrl {
    const configuredUrl = String.fromEnvironment('API_BASE_URL');
    if (configuredUrl.isNotEmpty) return configuredUrl;
    if (kReleaseMode) return 'https://mm-backend-kappa.vercel.app';
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:8000' : 'http://127.0.0.1:8000';
  }
  static const bool enableDemoLogin = kDebugMode;
  
  static const String googleWebClientId = '139665999955-jubvssfv8fteilk9imgouch9l8lkdfv8.apps.googleusercontent.com';
  static const String googleIosClientId = '139665999955-a2sj6nrcquabshnsjclj68ddumksfblh.apps.googleusercontent.com';

  // ───────────────────────── API endpoints ─────────────────────────
  // Grouped by feature; inside a feature, user (`/api/v1/user`) routes come
  // before manager (`/api/v1/admin`) routes.

  // Config & app content (public, managed in Django admin)
  static const String configEndPoint = '/api/v1/app/config';
  static const String contentPagesEndpoint = '/api/v1/app/pages';
  static const String faqsEndpoint = '/api/v1/app/faqs';
  static const String authTestEndpoint = '/api/v1/auth/test';

  // Auth
  static const String loginEndpoint = '/api/v1/auth/sign-in';
  static const String googleSignInEndpoint = '/api/v1/auth/google';
  static const String logoutEndpoint = '/api/v1/auth/logout';
  static const String pushDeviceEndpoint = '/api/v1/auth/push-device';
  static const String registerEndpoint = '/api/v1/auth/sign-up';
  static const String refreshTokenEndpoint = '/api/v1/auth/refresh-token';
  static const String profileEndpoint = '/api/v1/auth/update-profile';
  static const String forgotPasswordEndpoint = '/api/v1/auth/forgot-password';
  static const String forgetPasswordEndpoint = '/api/v1/auth/forget-password';
  static const String resetPasswordEndpoint = '/api/v1/auth/change-password';

  // Account — user
  static const String accountDeletionEndpoint = '/api/v1/user/account/delete';

  // Membership — user
  static const String membershipStatusEndpoint = '/api/v1/user/membership/status';
  static const String availableMessesEndpoint = '/api/v1/user/messes';
  static const String createMessEndpoint = '/api/v1/user/messes/create';
  static const String joinRequestEndpoint = '/api/v1/user/join-requests';
  static const String joinInviteEndpoint = '/api/v1/user/invites/accept';
  static const String leaveMessEndpoint = '/api/v1/user/membership/leave';
  static const String switchMembershipEndpoint = '/api/v1/user/membership/switch';
  static const String declineInviteEndpoint = '/api/v1/user/invites/decline';

  // Notifications — user
  static const String notificationsEndpoint = '/api/v1/user/notifications';
  static const String notificationsReadAllEndpoint = '$notificationsEndpoint/read-all';
  static const String notificationSettingsEndpoint = '$notificationsEndpoint/settings';

  // Notifications — web
  /// The public "Web Push certificate" key from Firebase (Project settings →
  /// Cloud Messaging). It is sent to every browser, so it belongs in the code;
  /// never put the private key here. Browser notifications are off while empty.
  static const String _webPushPublicKey = 'BDw29sEcCCDJQj2mMTEGvwXWRmC22bi3X3xGT5JQfJ06oobo7VO9iT_gvJI7LdGVE-kBXnkZzy4Wz0T9wsZ42KE';

  /// [_webPushPublicKey], unless a build passes `--dart-define=FIREBASE_VAPID_KEY=<key>`.
  // Redundant only while no key has been pasted above.
  // ignore: avoid_redundant_argument_values
  static const String webPushKey = String.fromEnvironment('FIREBASE_VAPID_KEY', defaultValue: _webPushPublicKey);

  // Membership — manager / acting manager
  static const String managerMembersEndpoint = '/api/v1/admin/members';
  static const String createTemporaryMemberEndpoint = '/api/v1/admin/members/temporary';
  static const String transferTargetsEndpoint = '/api/v1/admin/members/transfer-targets';
  static const String memberLookupEndpoint = '/api/v1/admin/member-lookup';
  static const String createInviteEndpoint = '/api/v1/admin/invites';
  static const String managerJoinRequestsEndpoint = '/api/v1/admin/join-requests';
  static const String joinRequestDecisionEndpoint = '/api/v1/admin/join-requests/decision';

  // Mess — user
  static const String messDetailsEndpoint = '/api/v1/user/mess';

  // Mess — manager / acting manager (not on the backend yet)
  static const String messUpdateEndpoint = '/api/v1/user/mess';

  // Seasons — user
  static const String mySeasonSummaryEndpoint = '/api/v1/user/season-summary';

  // Seasons — manager / acting manager
  static const String adminSeasonSummaryEndpoint = '/api/v1/admin/season-summary';
  static const String adminSeasonsEndpoint = '/api/v1/admin/seasons';
  static const String adminSeasonAutoCreateEndpoint = '/api/v1/admin/seasons/auto-create';

  // Notices — user
  static const String noticesEndpoint = '/api/v1/user/notices';

  // Notices — manager / acting manager
  static const String adminNoticesEndpoint = '/api/v1/admin/notices';

  // Meals — user
  static const String myMealsEndpoint = '/api/v1/user/meals';
  static const String mealRequestsEndpoint = '/api/v1/user/meal-requests';

  // Meals — manager / acting manager
  static const String adminMealsEndpoint = '/api/v1/admin/meals';
  static const String adminMealsBulkEndpoint = '/api/v1/admin/meals/bulk';
  static const String adminMealRequestsEndpoint = '/api/v1/admin/meal-requests';
  static const String adminMealRequestsApplyEndpoint = '/api/v1/admin/meal-requests/apply';

  // Deposits — user
  static const String myDepositsEndpoint = '/api/v1/user/deposits';

  // Deposits — manager / acting manager
  static const String adminDepositsEndpoint = '/api/v1/admin/deposits';

  // Funds — user
  static const String fundsEndpoint = '/api/v1/user/funds';

  // Funds — manager / acting manager
  static const String adminFundsEndpoint = '/api/v1/admin/funds';

  // Costs — user
  static const String costsEndpoint = '/api/v1/user/costs';

  // Costs — manager / acting manager
  static const String adminCostsEndpoint = '/api/v1/admin/costs';

  static const String opinionsEndpoint = '/api/v1/user/opinions';
  static const String adminOpinionsEndpoint = '/api/v1/admin/opinions';
  static const String pollsEndpoint = '/api/v1/user/polls';
  static const String adminPollsEndpoint = '/api/v1/admin/polls';
  static const String feedbacksEndpoint = '/api/v1/user/feedbacks';
  static const String adminFeedbacksEndpoint = '/api/v1/admin/feedbacks';

  // ───────────────────────── Storage keys ─────────────────────────
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String guestUserIdKey = 'guest_user_id';
  static const String languageCodeKey = 'language_code';
  static const String defaultLanguageCode = 'en';

  // Pagination
  static const int paginationLimit = 20;
  static const int paginationLimitSmall = 10;

  // Validation
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 32;

  // Timeouts (in seconds)
  static const int connectionTimeout = 30;
  static const int receiveTimeout = 30;

  // Error messages
  static const String networkErrorMessage = 'Network error. Please check your connection.';
  static const String serverErrorMessage = 'Server error. Please try again later.';
  static const String unknownErrorMessage = 'An unknown error occurred.';
  static const String validationErrorMessage = 'Please check your input and try again.';

  static final List<LanguageModel> languages = [
    LanguageModel(code: 'bn', name: 'Bangla', nativeName: 'বাংলা'),

    LanguageModel(code: 'en', name: 'English', nativeName: 'English'),

    LanguageModel(code: 'ar', name: 'Arabic', nativeName: 'العربية'),
  ];
}
