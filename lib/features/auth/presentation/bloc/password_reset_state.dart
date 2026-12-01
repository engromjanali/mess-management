import 'package:freezed_annotation/freezed_annotation.dart';

part 'password_reset_state.freezed.dart';

/// State machine for the forgot-password / reset-password flow.
@Freezed(toJson: false, fromJson: false)
class PasswordResetState with _$PasswordResetState {
  /// Step 1: awaiting the email or phone to send a code to.
  const factory PasswordResetState.initial() = PasswordResetInitial;

  /// A request is in flight.
  const factory PasswordResetState.loading() = PasswordResetLoading;

  /// Step 2: a code was sent to [identifier]; awaiting code + new password.
  const factory PasswordResetState.otpSent(String identifier) = PasswordResetOtpSent;

  /// The password was reset successfully.
  const factory PasswordResetState.success() = PasswordResetSuccess;

  /// Something failed; [error] is shown through `showErrorSnackBar`. [identifier]
  /// keeps the UI on the code step after an error there.
  const factory PasswordResetState.error(Object error, {String? identifier}) = PasswordResetError;
}
