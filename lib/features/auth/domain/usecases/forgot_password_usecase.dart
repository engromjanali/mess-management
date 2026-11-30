import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/auth/domain/repositories/auth_repository.dart';

/// Forgot-password use case - sends a reset code to an email or phone number.
@lazySingleton
class ForgotPasswordUseCase implements UseCase<void, String> {
  final AuthRepository _repository;

  ForgotPasswordUseCase(this._repository);

  @override
  ResultFuture<void> call(String identifier) {
    return _repository.forgotPassword(identifier: identifier);
  }
}
