import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/common_extensions.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/common_labeled_input_item_widget.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Sign-up form carrying over the legacy fields: full name, email, phone
/// (with country code) and password.
class RegisterFormWidget extends StatefulWidget {
  const RegisterFormWidget({
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.phoneController,
    required this.passwordController,
    required this.onRegister,
    this.countryDialCode = '+880',
    this.onCountryChanged,
    this.isLoading = false,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController passwordController;
  final VoidCallback onRegister;
  final String countryDialCode;
  final ValueChanged<CountryCode>? onCountryChanged;
  final bool isLoading;

  @override
  State<RegisterFormWidget> createState() => _RegisterFormWidgetState();
}

class _RegisterFormWidgetState extends State<RegisterFormWidget> {
  /// Brand green kept identical in light and dark mode so the field prefix
  /// icons stay visible against both backgrounds.
  static const Color _prefixIconColor = Color(0xFF1FA463);

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _passwordFocus = FocusNode();

  @override
  void dispose() {
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _submit() {
    if (!widget.isLoading) widget.onRegister();
  }

  String? _validateEmail(String? value) {
    if (value != null && value.isNotEmpty && !value.isValidEmail) {
      return context.local.validation_invalid_email;
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value != null && value.isNotEmpty && (value.length < 10 || int.tryParse(value) == null)) {
      return context.local.validation_invalid_phone;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Full name
          CommonLabeledInputItemWidget(
            label: context.local.fullName,
            hintText: context.local.uiEnterYourFullName,
            controller: widget.nameController,
            keyboardType: TextInputType.name,
            focusNode: _nameFocus,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => _emailFocus.requestFocus(),
            prefixIcon: const Icon(Icons.person_outline_rounded),
            prefixIconColor: _prefixIconColor,
            borderRadius: Dimensions.radiusLarge,
            isRequired: true,
          ),
          const SizedBox(height: Dimensions.spaceDefault),

          // Email (optional, but at least one of email/phone is required)
          CommonLabeledInputItemWidget(
            label: context.local.email,
            hintText: context.local.email,
            controller: widget.emailController,
            keyboardType: TextInputType.emailAddress,
            focusNode: _emailFocus,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
            prefixIcon: const Icon(Icons.alternate_email_rounded),
            prefixIconColor: _prefixIconColor,
            borderRadius: Dimensions.radiusLarge,
            validator: _validateEmail,
          ),
          const SizedBox(height: Dimensions.spaceDefault),

          // Phone with country code (optional, but at least one of email/phone is required)
          CommonLabeledInputItemWidget(
            label: context.local.supportChannelPhone,
            hintText: context.local.phoneNumber,
            controller: widget.phoneController,
            keyboardType: TextInputType.phone,
            focusNode: _phoneFocus,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
            countryDialCode: widget.countryDialCode,
            onCountryChanged: widget.onCountryChanged,
            borderRadius: Dimensions.radiusLarge,
            validator: _validatePhone,
          ),
          const SizedBox(height: Dimensions.spaceDefault),

          // Password
          CommonLabeledInputItemWidget(
            label: context.local.password,
            hintText: context.local.password,
            controller: widget.passwordController,
            keyboardType: TextInputType.visiblePassword,
            focusNode: _passwordFocus,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            prefixIconColor: _prefixIconColor,
            borderRadius: Dimensions.radiusLarge,
            isRequired: true,
            passwordLength: 6,
          ),
          const SizedBox(height: Dimensions.spaceLarge),

          // Primary action
          SizedBox(
            height: Dimensions.buttonHeight,
            child: ElevatedButton(
              onPressed: widget.isLoading ? null : widget.onRegister,
              style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge))),
              child: widget.isLoading
                  ? const SizedBox(
                      height: Dimensions.iconSizeDefault,
                      width: Dimensions.iconSizeDefault,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Text(context.local.uiCreateAccount, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
            ),
          ),
        ],
      ),
    );
  }
}
