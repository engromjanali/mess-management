import 'package:mess_pilot/features/auth/data/models/user_model.dart';

/// Abstract data source interface for authentication
///
/// This interface defines the contract for both remote and local data sources.
/// Implementations:
/// - AuthRemoteDataSourceImpl: Handles API calls
/// - AuthLocalDataSourceImpl: Handles local storage (future implementation)
abstract class AuthDataSource {
  /// Authenticate user with email and password
  Future<UserModel> login({required String email, required String password});

  /// Exchanges a Google OAuth ID token for the app's own JWT session
  Future<UserModel> googleLogin({required String idToken});

  /// Register a new account and return the signed-in user
  Future<UserModel> register({required String fullName, required String password, String? email, String? phone});

  /// Asks the backend to send a password-reset code to [identifier]: by email
  /// for an email address, by SMS for a phone number (E.164).
  Future<void> forgotPassword({required String identifier});

  /// Sets a new password with the code sent to [identifier].
  Future<void> resetPassword({required String identifier, required String otp, required String password});

  /// Log out the current user
  Future<void> logout();

  /// Get the currently authenticated user
  Future<UserModel?> getCurrentUser();

  /// Update the signed-in user's profile (optionally with a new photo) and return the saved user
  Future<UserModel> updateProfile({required String fullName, required String email, required String phone, String? address, List<int>? photoBytes, String? photoName, String? password});

  /// Schedules deletion of the signed-in account (60 days ahead); returns when it takes effect
  Future<DateTime> requestAccountDeletion({required String password, String? reason});

  /// Cancels a scheduled account deletion
  Future<void> cancelAccountDeletion();
}
