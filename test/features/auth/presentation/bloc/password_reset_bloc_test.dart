import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/errors/failures.dart' hide Failure;
import 'package:mess_pilot/features/auth/domain/repositories/auth_repository.dart';
import 'package:mess_pilot/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:mess_pilot/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/password_reset_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/password_reset_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/password_reset_state.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'password_reset_bloc_test.mocks.dart';

@GenerateMocks([AuthRepository])
void main() {
  const phone = '+8801712345678';
  late MockAuthRepository repository;
  late PasswordResetBloc bloc;

  setUpAll(() {
    provideDummy<Result<void>>(Success(data: null));
  });

  setUp(() {
    repository = MockAuthRepository();
    bloc = PasswordResetBloc(ForgotPasswordUseCase(repository), ResetPasswordUseCase(repository));
  });

  tearDown(() => bloc.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a texted code keeps the code step after a failed reset', () async {
    when(repository.forgotPassword(identifier: phone)).thenAnswer((_) async => Success(data: null));
    const failure = ServerFailure(message: 'The reset code is incorrect.', statusCode: 400);
    when(repository.resetPassword(identifier: phone, otp: '111111', password: 'secret1')).thenAnswer((_) async => Failure(error: failure));

    bloc.add(const PasswordResetEvent.otpRequested(identifier: phone));
    await settle();
    expect(bloc.state, const PasswordResetState.otpSent(phone));

    bloc.add(const PasswordResetEvent.passwordSubmitted(identifier: phone, otp: '111111', password: 'secret1'));
    await settle();
    expect(bloc.state, const PasswordResetState.error(failure, identifier: phone));
  });

  test('an emailed code keeps the code step and passes the identifier through', () async {
    when(repository.forgotPassword(identifier: 'a@b.com')).thenAnswer((_) async => Success(data: null));
    when(repository.resetPassword(identifier: 'a@b.com', otp: '123456', password: 'secret1')).thenAnswer((_) async => Success(data: null));

    bloc.add(const PasswordResetEvent.otpRequested(identifier: 'a@b.com'));
    await settle();
    expect(bloc.state, const PasswordResetState.otpSent('a@b.com'));

    bloc.add(const PasswordResetEvent.passwordSubmitted(identifier: 'a@b.com', otp: '123456', password: 'secret1'));
    await settle();
    expect(bloc.state, const PasswordResetState.success());
  });
}
