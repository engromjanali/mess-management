import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/core/widgets/home_back_button.dart';
import 'package:mess_pilot/features/home/presentation/widgets/main_page_body.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/widgets/common_labeled_input_item_widget.dart';
import 'package:mess_pilot/features/auth/domain/entities/user_entity.dart';
import 'package:mess_pilot/features/auth/domain/usecases/update_profile_usecase.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

/// Edit the signed-in user's photo, name, email, phone, password and address.
class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthBloc, UserEntity?>((bloc) => bloc.state.maybeWhen(authenticated: (user) => user, orElse: () => null));
    final showWebAppBar = MainPageBody.showWebAppBar(context);
    return Scaffold(
      endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
      appBar: showWebAppBar ? null : AppBar(leading: const HomeBackButton(), title: Text(context.local.editProfile)),
      body: MainPageBody(title: context.local.editProfile, child: user == null ? const Center(child: AppLoader()) : _EditProfileForm(user: user)),
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  const _EditProfileForm({required this.user});
  final UserEntity user;

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  /// Brand green kept identical in light and dark mode, matching the auth forms.
  static const Color _prefixIconColor = Color(0xFF1FA463);
  static final RegExp _phonePattern = RegExp(r'^\+?\d{10,15}$');

  final _formKey = GlobalKey<FormState>();
  late String _dialCode = _dialCodeOf(widget.user.phone);
  late final _nameController = TextEditingController(text: widget.user.name);
  late final _emailController = TextEditingController(text: widget.user.email);
  late final _phoneController = TextEditingController(text: _nationalNumber(widget.user.phone));
  late final _addressController = TextEditingController(text: widget.user.address ?? '');
  final _passwordController = TextEditingController();
  bool _saving = false;
  Uint8List? _photoBytes;
  String? _photoName;

  /// Splits a stored phone into its dial code and national number so the
  /// country picker and the text field don't duplicate the prefix.
  static String _normalizedPhone(String? phone) => (phone ?? '').replaceAll(RegExp(r'[^\d+]'), '');

  static String _dialCodeOf(String? phone) {
    final value = _normalizedPhone(phone);
    if (!value.startsWith('+')) return '+880';
    final match = codes
        .map((country) => country['dial_code'] ?? '')
        .where((code) => code.isNotEmpty && value.startsWith(code))
        .fold<String>('', (longest, code) => code.length > longest.length ? code : longest);
    return match.isEmpty ? '+880' : match;
  }

  static String _nationalNumber(String? phone) {
    final value = _normalizedPhone(phone);
    final code = _dialCodeOf(value);
    final national = value.startsWith(code) ? value.substring(code.length) : value;
    return national.replaceFirst(RegExp(r'^0+'), '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validatePhone(String? value) {
    final phone = (value ?? '').trim();
    if (phone.isEmpty) return null;
    return _phonePattern.hasMatch(phone) ? null : context.local.validation_invalid_phone;
  }

  /// Picks a downscaled gallery image; it is uploaded only when the form is saved.
  Future<void> _pickPhoto() async {
    if (_saving) return;
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoName = file.name;
      });
    } catch (_) {
      if (mounted) context.showErrorSnackBar(context.local.photoAccessError);
    }
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final password = _passwordController.text;
    final nationalNumber = _phoneController.text.trim().replaceFirst(RegExp(r'^0+'), '');
    final result = await getIt<UpdateProfileUseCase>()(
      UpdateProfileParams(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: nationalNumber.isEmpty ? '' : '$_dialCode$nationalNumber',
        address: _addressController.text.trim(),
        password: password.isEmpty ? null : password,
        photoBytes: _photoBytes,
        photoName: _photoName,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);

    result.when(
      success: (success) {
        context.read<AuthBloc>().add(AuthEvent.userUpdated(success.data));
        context.showSuccessSnackBar(context.local.profileUpdated);
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
      },
      failure: (failure) => context.showErrorSnackBar(failure.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
          key: _formKey,
          child: AppPageScrollView(
            maxWidth: PageLayout.contentMaxWidth,
            padding: EdgeInsets.symmetric(horizontal: PageLayout.sidePadding(context), vertical: Dimensions.paddingSizeLarge),
            children: [
              Center(child: _PhotoPicker(photoUrl: widget.user.photoUrl, pickedBytes: _photoBytes, onTap: _saving ? null : _pickPhoto)),
              const SizedBox(height: Dimensions.spaceLarge),
              CommonLabeledInputItemWidget(
                label: context.local.fullName,
                hintText: context.local.fullName,
                controller: _nameController,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(Icons.person_outline_rounded),
                prefixIconColor: _prefixIconColor,
                borderRadius: Dimensions.radiusLarge,
                isRequired: true,
              ),
              const SizedBox(height: Dimensions.spaceDefault),
              CommonLabeledInputItemWidget(
                label: context.local.email,
                hintText: context.local.email,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(Icons.alternate_email_rounded),
                prefixIconColor: _prefixIconColor,
                borderRadius: Dimensions.radiusLarge,
                isRequired: true,
              ),
              const SizedBox(height: Dimensions.spaceDefault),
              CommonLabeledInputItemWidget(
                label: context.local.phone,
                hintText: context.local.phoneNumber,
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                validator: _validatePhone,
                textInputAction: TextInputAction.next,
                countryDialCode: _dialCode,
                onCountryChanged: (code) => setState(() => _dialCode = code.dialCode ?? _dialCode),
                borderRadius: Dimensions.radiusLarge,
              ),
              const SizedBox(height: Dimensions.spaceDefault),
              CommonLabeledInputItemWidget(
                label: context.local.password,
                hintText: context.local.passwordLeaveBlankHint,
                controller: _passwordController,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                prefixIconColor: _prefixIconColor,
                borderRadius: Dimensions.radiusLarge,
                passwordLength: 6,
              ),
              const SizedBox(height: Dimensions.spaceDefault),
              CommonLabeledInputItemWidget(
                label: context.local.address,
                hintText: context.local.addressOptional,
                controller: _addressController,
                keyboardType: TextInputType.streetAddress,
                maxLines: 3,
                minLines: 1,
                prefixIcon: const Icon(Icons.location_on_outlined),
                prefixIconColor: _prefixIconColor,
                borderRadius: Dimensions.radiusLarge,
              ),
              const SizedBox(height: Dimensions.spaceLarge),
              SizedBox(
                height: Dimensions.buttonHeight,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge))),
                  child: _saving
                      ? const SizedBox(height: Dimensions.iconSizeDefault, width: Dimensions.iconSizeDefault, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : Text(context.local.save, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
                ),
              ),
            ],
          ),
    );
  }
}

/// Avatar with a camera badge; shows the picked image, else the saved photo, else a person icon.
class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.photoUrl, required this.pickedBytes, required this.onTap});
  final String? photoUrl;
  final Uint8List? pickedBytes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final image = pickedBytes != null ? MemoryImage(pickedBytes!) as ImageProvider : (photoUrl?.isNotEmpty ?? false) ? NetworkImage(photoUrl!) : null;
    return Semantics(
      button: true,
      label: context.local.changeProfilePhoto,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Stack(
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: colors.primaryColor.withValues(alpha: 0.15),
              backgroundImage: image,
              child: image == null ? Icon(Icons.person_rounded, size: 48, color: colors.primaryColor) : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: CircleAvatar(
                radius: 16,
                backgroundColor: colors.primaryColor,
                child: const Icon(Icons.camera_alt_rounded, size: Dimensions.iconSizeSmall, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
