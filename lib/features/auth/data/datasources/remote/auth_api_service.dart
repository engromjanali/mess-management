import 'package:mess_pilot/core/notifications/season_notification_service.dart';
import 'package:dio/dio.dart';
import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/features/auth/data/models/user_model.dart';

/// Auth API service using ApiClient.
///
/// The Django backend returns `{ access, refresh, user }` on login/register;
/// this service persists the tokens on the [ApiClient] and hands the caller the
/// parsed [UserModel].
class AuthApiService {
  final ApiClient _apiClient;

  AuthApiService(this._apiClient);

  Future<UserModel> login(Map<String, dynamic> body) async {
    final response = await _apiClient.post(AppConstants.loginEndpoint, data: body);
    return _handleAuthResponse(response.data as Map<String, dynamic>);
  }

  Future<UserModel> register(Map<String, dynamic> body) async {
    final response = await _apiClient.post(AppConstants.registerEndpoint, data: body);
    return _handleAuthResponse(response.data as Map<String, dynamic>);
  }

  /// Signs in with a Google OAuth ID token, creating the account if needed.
  Future<UserModel> googleLogin(String idToken) async {
    final response = await _apiClient.post(AppConstants.googleSignInEndpoint, data: {'id_token': idToken});
    return _handleAuthResponse(response.data as Map<String, dynamic>);
  }

  Future<void> forgotPassword(Map<String, dynamic> body) async {
    await _apiClient.post(AppConstants.forgotPasswordEndpoint, data: body);
  }

  Future<void> resetPassword(Map<String, dynamic> body) async {
    await _apiClient.post(AppConstants.resetPasswordEndpoint, data: body);
  }

  Future<void> logout() async {
    await SeasonNotificationService.instance?.signOut();
    try {
      await _apiClient.post(AppConstants.logoutEndpoint);
    } on Exception {
      // Local sign-out still succeeds when the server is unavailable.
    } finally {
      await _apiClient.clearTokens();
    }
  }

  Future<UserModel> getCurrentUser() async {
    final response = await _apiClient.get(AppConstants.profileEndpoint, options: Options(extra: {'sensitive': true}));
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// PATCHes the profile (JSON map or multipart `FormData`); the backend replies `{ message, user }`.
  Future<UserModel> updateProfile(Object body) async {
    final response = await _apiClient.patch(AppConstants.profileEndpoint, data: body);
    return UserModel.fromJson((response.data as Map<String, dynamic>)['user'] as Map<String, dynamic>);
  }

  /// Schedules account deletion; the backend replies `{ message, deletion_scheduled_for }`.
  Future<DateTime> requestAccountDeletion(Map<String, dynamic> body) async {
    final response = await _apiClient.post(AppConstants.accountDeletionEndpoint, data: body);
    return DateTime.parse((response.data as Map<String, dynamic>)['deletion_scheduled_for'] as String).toLocal();
  }

  Future<void> cancelAccountDeletion() async {
    await _apiClient.delete(AppConstants.accountDeletionEndpoint);
  }

  /// Stores the tokens from an auth response and returns the embedded user.
  Future<UserModel> _handleAuthResponse(Map<String, dynamic> data) async {
    await _apiClient.updateToken(data['access_token'] as String?);
    await _apiClient.updateRefreshToken(data['refresh_token'] as String?);
    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }
}
