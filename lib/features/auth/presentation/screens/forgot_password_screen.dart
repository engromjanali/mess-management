import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/widgets/common_labeled_input_item_widget.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/password_reset_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/password_reset_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/password_reset_state.dart';
import 'package:mess_pilot/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Two-step forgot-password screen: the backend sends a code to an email (by
/// email) or a phone number (by SMS), then the code is submitted with a new password.
class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<PasswordResetBloc>(),
      child: const _ForgotPasswordView(),
    );
  }
}

class _ForgotPasswordView extends StatefulWidget {
  const _ForgotPasswordView();

  @override
  State<_ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<_ForgotPasswordView> {
  static const Color _prefixIconColor = Color(0xFF1FA463);

  /// Input made only of digits is treated as a phone number (same rule as sign-in).
  static final RegExp _digitsOnly = RegExp(r'^\d+$');

  final _identifierFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  String _dialCode = '+880';
  bool _isPhone = false;

  @override
  void initState() {
    super.initState();
    _identifierController.addListener(_updateInputMode);
  }

  @override
  void dispose() {
    _identifierController.removeListener(_updateInputMode);
    _identifierController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _updateInputMode() {
    final isPhone = _digitsOnly.hasMatch(_identifierController.text.trim());
    if (isPhone != _isPhone) setState(() => _isPhone = isPhone);
  }

  void _requestOtp() {
    if (!_identifierFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final input = _identifierController.text.trim();
    // A phone number is sent in E.164: dial code + number without the trunk zero, as at sign-in.
    final identifier = _isPhone ? '$_dialCode${input.replaceFirst(RegExp(r'^0+'), '')}' : input;
    context.read<PasswordResetBloc>().add(PasswordResetEvent.otpRequested(identifier: identifier));
  }

  void _submitReset(String identifier) {
    if (!_resetFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<PasswordResetBloc>().add(
      PasswordResetEvent.passwordSubmitted(identifier: identifier, otp: _otpController.text.trim(), password: _passwordController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PasswordResetBloc, PasswordResetState>(
      listener: (context, state) {
        state.maybeWhen(
          otpSent: (identifier) => context.showInfoSnackBar(context.local.resetCodeSentTo(identifier)),
          success: () {
            context.showSuccessSnackBar(context.local.passwordResetComplete);
            _goBack();
          },
          error: (error, _) => context.showErrorSnackBar(error),
          orElse: () {},
        );
      },
      builder: (context, state) {
        final isLoading = state.maybeWhen(loading: () => true, orElse: () => false);
        final identifier = state.maybeWhen(
          otpSent: (identifier) => identifier,
          error: (_, identifier) => identifier,
          orElse: () => null,
        );

        return AuthScaffold(
          icon: Icons.lock_reset_rounded,
          logoShadow: true,
          title: context.local.uiResetPassword,
          subtitle: identifier == null ? context.local.resetPasswordPrompt : context.local.resetCodeInstructions(identifier),
          footer: AuthFooterPrompt(promptText: context.local.uiRememberedPrompt, actionText: context.local.login, onTap: _goBack),
          child: identifier == null
              ? _buildIdentifierForm(context, isLoading)
              : _buildResetForm(context, identifier, isLoading),
        );
      },
    );
  }

  Widget _buildIdentifierForm(BuildContext context, bool isLoading) {
    return Form(
      key: _identifierFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Email or phone (switches to phone mode with a country code when only digits are typed)
          CommonLabeledInputItemWidget(
            label: context.local.emailOrPhone,
            hintText: context.local.emailOrPhone,
            controller: _identifierController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _requestOtp(),
            prefixIcon: const Icon(Icons.alternate_email_rounded),
            prefixIconColor: _prefixIconColor,
            isPhoneField: _isPhone,
            countryDialCode: _dialCode,
            onCountryChanged: (code) => _dialCode = code.dialCode ?? _dialCode,
            borderRadius: Dimensions.radiusLarge,
            isRequired: true,
          ),
          const SizedBox(height: Dimensions.spaceLarge),
          _primaryButton(context, label: context.local.uiSendResetCode, isLoading: isLoading, onPressed: _requestOtp),
        ],
      ),
    );
  }

  Widget _buildResetForm(BuildContext context, String identifier, bool isLoading) {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CommonLabeledInputItemWidget(
            label: context.local.uiResetCode,
            hintText: context.local.ui6DigitCode,
            controller: _otpController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            prefixIcon: const Icon(Icons.pin_outlined),
            prefixIconColor: _prefixIconColor,
            borderRadius: Dimensions.radiusLarge,
            isRequired: true,
          ),
          const SizedBox(height: Dimensions.spaceDefault),
          CommonLabeledInputItemWidget(
            label: context.local.uiNewPassword,
            hintText: context.local.password,
            controller: _passwordController,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitReset(identifier),
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            prefixIconColor: _prefixIconColor,
            borderRadius: Dimensions.radiusLarge,
            isRequired: true,
            passwordLength: 6,
          ),
          const SizedBox(height: Dimensions.spaceLarge),
          _primaryButton(context, label: context.local.uiResetPassword, isLoading: isLoading, onPressed: () => _submitReset(identifier)),
          TextButton(
            onPressed: isLoading ? null : () => context.read<PasswordResetBloc>().add(const PasswordResetEvent.restarted()),
            child: Text(
              context.local.useAnotherEmailOrPhone,
              style: AppTextStyles.sfProRoundedMedium.copyWith(color: context.primaryColor, fontSize: Dimensions.fontSizeDefault),
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton(BuildContext context, {required String label, required bool isLoading, required VoidCallback onPressed}) {
    return SizedBox(
      height: Dimensions.buttonHeight,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge))),
        child: isLoading
            ? const SizedBox(
                height: Dimensions.iconSizeDefault,
                width: Dimensions.iconSizeDefault,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
              )
            : Text(label, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
      ),
    );
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.getLoginRoute());
    }
  }
}
