import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/features/auth/domain/entities/user_entity.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:mess_pilot/features/auth/presentation/widgets/register_form_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Modern sign-up screen — gradient hero + floating form sheet.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  String _dialCode = '+880';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleRegister() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    if (email.isEmpty && phone.isEmpty) {
      context.showErrorSnackBar(context.local.validationEmailOrPhoneRequired);
      return;
    }
    context.read<AuthBloc>().add(
      AuthEvent.registerRequested(
        fullName: _nameController.text.trim(),
        email: email.isEmpty ? null : email,
        password: _passwordController.text,
        // Same E.164 form sign-in and phone reset send: no trunk zero after the dial code.
        phone: phone.isEmpty ? null : '$_dialCode${phone.replaceFirst(RegExp(r'^0+'), '')}',
      ),
    );
  }

  void _goToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.getLoginRoute());
    }
  }

  /// On success the backend returns tokens, so we sign the user straight in.
  void _onAuthenticated(UserEntity user) {
    context.showSuccessSnackBar(context.local.welcome(user.name));
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        state.maybeWhen(
          error: (message) => context.showErrorSnackBar(message),
          authenticated: (user) => _onAuthenticated(user),
          orElse: () {},
        );
      },
      builder: (context, state) {
        final isLoading = state.maybeWhen(loading: () => true, orElse: () => false);

        return AuthScaffold(
          icon: Icons.person_add_alt_1_rounded,
          logoShadow: true,
          title: context.local.uiCreateAccount,
          subtitle: context.local.uiJoinAndStartManagingYourMess,
          footer: AuthFooterPrompt(promptText: context.local.uiHaveAccountPrompt, actionText: context.local.login, onTap: _goToLogin),
          child: RegisterFormWidget(
            formKey: _formKey,
            nameController: _nameController,
            emailController: _emailController,
            phoneController: _phoneController,
            passwordController: _passwordController,
            countryDialCode: _dialCode,
            onCountryChanged: (code) => _dialCode = code.dialCode ?? _dialCode,
            onRegister: _handleRegister,
            isLoading: isLoading,
          ),
        );
      },
    );
  }
}
