import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/errors/error_handler.dart';
import 'package:mess_pilot/features/auth/domain/entities/user_entity.dart';
import 'package:mess_pilot/features/auth/domain/repositories/auth_repository.dart';
import 'package:mess_pilot/features/auth/data/datasources/interfaces/auth_data_source.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final AuthDataSource _dataSource;

  AuthRepositoryImpl(this._dataSource);

  @override
  ResultFuture<UserEntity> login({required String email, required String password}) =>
      guardResult(() async => (await _dataSource.login(email: email, password: password)).toEntity());

  @override
  ResultFuture<UserEntity> googleLogin({required String idToken}) =>
      guardResult(() async => (await _dataSource.googleLogin(idToken: idToken)).toEntity());

  @override
  ResultFuture<void> logout() => guardResult(() => _dataSource.logout());

  @override
  ResultFuture<UserEntity?> getCurrentUser() =>
      guardResult(() async => (await _dataSource.getCurrentUser())?.toEntity());

  @override
  ResultFuture<UserEntity> register({required String fullName, String? email, required String password, String? phone}) =>
      guardResult(() async => (await _dataSource.register(fullName: fullName, email: email, password: password, phone: phone)).toEntity());

  @override
  ResultFuture<void> forgotPassword({required String identifier}) =>
      guardResult(() => _dataSource.forgotPassword(identifier: identifier));

  @override
  ResultFuture<void> resetPassword({required String identifier, required String otp, required String password}) =>
      guardResult(() => _dataSource.resetPassword(identifier: identifier, otp: otp, password: password));

  @override
  ResultFuture<UserEntity> updateProfile({required String fullName, required String email, required String phone, String? address, List<int>? photoBytes, String? photoName, String? password}) =>
      guardResult(() async => (await _dataSource.updateProfile(fullName: fullName, email: email, phone: phone, address: address, photoBytes: photoBytes, photoName: photoName, password: password)).toEntity());

  @override
  ResultFuture<DateTime> requestAccountDeletion({required String password, String? reason}) =>
      guardResult(() => _dataSource.requestAccountDeletion(password: password, reason: reason));

  @override
  ResultFuture<void> cancelAccountDeletion() => guardResult(() => _dataSource.cancelAccountDeletion());
}
