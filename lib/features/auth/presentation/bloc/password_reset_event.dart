import 'package:freezed_annotation/freezed_annotation.dart';

part 'password_reset_event.freezed.dart';

/// Events for the forgot-password / reset-password flow.
@Freezed(toJson: false, fromJson: false)
class PasswordResetEvent with _$PasswordResetEvent {
  /// Send a reset code to [identifier]: an email, or a phone number with its dial code.
  const factory PasswordResetEvent.otpRequested({required String identifier}) = OtpRequested;

  /// Submit the [otp] sent to [identifier] together with the [password] to set.
  const factory PasswordResetEvent.passwordSubmitted({required String identifier, required String otp, required String password}) = PasswordSubmitted;

  /// Reset the flow back to its initial (request-code) step.
  const factory PasswordResetEvent.restarted() = PasswordResetRestarted;
}
