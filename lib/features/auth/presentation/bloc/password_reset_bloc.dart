import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:mess_pilot/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/password_reset_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/password_reset_state.dart';

/// Drives the two-step forgot-password flow: send a code to an email or phone,
/// then reset the password with that code.
@injectable
class PasswordResetBloc extends Bloc<PasswordResetEvent, PasswordResetState> {
  final ForgotPasswordUseCase _forgotPasswordUseCase;
  final ResetPasswordUseCase _resetPasswordUseCase;

  PasswordResetBloc(this._forgotPasswordUseCase, this._resetPasswordUseCase) : super(const PasswordResetState.initial()) {
    on<PasswordResetEvent>(_onEvent);
  }

  Future<void> _onEvent(PasswordResetEvent event, Emitter<PasswordResetState> emit) async {
    await event.when(
      otpRequested: (identifier) => _handleOtpRequested(identifier, emit),
      passwordSubmitted: (identifier, otp, password) => _handlePasswordSubmitted(identifier, otp, password, emit),
      restarted: () async => emit(const PasswordResetState.initial()),
    );
  }

  Future<void> _handleOtpRequested(String identifier, Emitter<PasswordResetState> emit) async {
    emit(const PasswordResetState.loading());

    final result = await _forgotPasswordUseCase(identifier);

    result.when(
      success: (_) => emit(PasswordResetState.otpSent(identifier)),
      failure: (failure) => emit(PasswordResetState.error(failure.error)),
    );
  }

  Future<void> _handlePasswordSubmitted(String identifier, String otp, String password, Emitter<PasswordResetState> emit) async {
    emit(const PasswordResetState.loading());

    final result = await _resetPasswordUseCase(ResetPasswordParams(identifier: identifier, otp: otp, password: password));

    result.when(
      success: (_) => emit(const PasswordResetState.success()),
      failure: (failure) => emit(PasswordResetState.error(failure.error, identifier: identifier)),
    );
  }
}
