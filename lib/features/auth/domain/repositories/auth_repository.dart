import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/features/auth/domain/entities/user_entity.dart';

/// Auth repository interface (abstraction in domain layer)
abstract class AuthRepository {
  ResultFuture<UserEntity> login({required String email, required String password});

  ResultFuture<UserEntity> googleLogin({required String idToken});

  ResultFuture<UserEntity> register({required String fullName, required String password, String? email, String? phone});

  ResultFuture<void> forgotPassword({required String identifier});

  ResultFuture<void> resetPassword({required String identifier, required String otp, required String password});

  ResultFuture<void> logout();

  ResultFuture<UserEntity?> getCurrentUser();

  ResultFuture<UserEntity> updateProfile({required String fullName, required String email, required String phone, String? address, List<int>? photoBytes, String? photoName, String? password});

  /// Schedules deletion of the signed-in account; returns when it takes effect.
  ResultFuture<DateTime> requestAccountDeletion({required String password, String? reason});

  ResultFuture<void> cancelAccountDeletion();
}
