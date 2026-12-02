import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/features/auth/data/models/user_model.dart';
import 'package:mess_pilot/features/auth/data/datasources/interfaces/auth_data_source.dart';
import 'package:mess_pilot/features/auth/data/datasources/remote/auth_api_service.dart';
import 'package:mess_pilot/features/auth/data/services/google_sign_in_service.dart';

/// Remote data source implementation for authentication
@LazySingleton(as: AuthDataSource)
class AuthRemoteDataSourceImpl implements AuthDataSource {
  final AuthApiService _apiService;

  AuthRemoteDataSourceImpl(this._apiService);

  @override
  Future<UserModel> login({required String email, required String password}) async {
    // `email` carries either an email or a phone number (with dial code).
    final type = _identifierType(email);
    return _apiService.login({'type': type, type: email, 'password': password});
  }

  @override
  Future<UserModel> googleLogin({required String idToken}) {
    return _apiService.googleLogin(idToken);
  }

  @override
  Future<UserModel> register({required String fullName, required String password, String? email, String? phone}) async {
    return _apiService.register({'full_name': fullName, 'password': password, if (email != null && email.isNotEmpty) 'email': email, if (phone != null && phone.isNotEmpty) 'phone': phone});
  }

  @override
  Future<void> forgotPassword({required String identifier}) async {
    final type = _identifierType(identifier);
    await _apiService.forgotPassword({'type': type, type: identifier});
  }

  @override
  Future<void> resetPassword({required String identifier, required String otp, required String password}) async {
    final type = _identifierType(identifier);
    await _apiService.resetPassword({'type': type, type: identifier, 'otp': otp, 'password': password});
  }

  @override
  Future<void> logout() async {
    await _apiService.logout();
    if (!GoogleSignInService.instance.isSupported) return;
    try {
      await GoogleSignInService.instance.signOut();
    } catch (_) {
      // The backend session is already cleared; a missing Google session is fine.
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    return _apiService.getCurrentUser();
  }

  @override
  Future<UserModel> updateProfile({required String fullName, required String email, required String phone, String? address, List<int>? photoBytes, String? photoName, String? password}) async {
    final body = <String, dynamic>{'full_name': fullName, 'email': email, 'phone': phone, 'address': address ?? ''};
    if (password != null && password.isNotEmpty) body['password'] = password;
    if (photoBytes == null) return _apiService.updateProfile(body);
    // A new photo is sent as multipart; the backend stores it in Cloudinary.
    return _apiService.updateProfile(FormData.fromMap({...body, 'photo': MultipartFile.fromBytes(photoBytes, filename: photoName ?? 'profile.jpg')}));
  }

  @override
  Future<DateTime> requestAccountDeletion({required String password, String? reason}) => _apiService.requestAccountDeletion({'password': password, 'reason': ?reason});

  @override
  Future<void> cancelAccountDeletion() => _apiService.cancelAccountDeletion();

  /// The backend's `type` for a login or reset identifier: without `@` it is a phone number with its dial code.
  static String _identifierType(String identifier) => identifier.contains('@') ? 'email' : 'phone';
}
