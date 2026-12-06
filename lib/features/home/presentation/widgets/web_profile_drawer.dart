import 'package:mess_pilot/core/widgets/app_user_avatar.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/features/auth/domain/entities/user_entity.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/home/presentation/widgets/profile_menu.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_title.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Desktop / big-tablet profile drawer (the `endDrawer` opened from the
/// `DashboardTopBar`). It offers the same features as the phone profile
/// screen — see [profileMenuSections]; the header opens the profile screen.
class WebProfileDrawer extends StatelessWidget {
  const WebProfileDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.maybeWhen(authenticated: (user) => user, orElse: () => null);
    final canManage = context.watch<RoleCubit>().state.canManage;

    return Drawer(
      width: 380,
      child: SafeArea(
        child: Column(
          children: [
            _DrawerHeader(user: user, onTap: () => _navigate(context, AppRoutes.profile)),
            Divider(height: 1, color: context.customThemeColors.borderColor),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
                children: [
                  for (final section in profileMenuSections(context, canManage: canManage, deletionScheduledFor: user?.deletionScheduledFor)) ...[
                    SectionTitle(title: section.title),
                    _DrawerCard(
                      children: [for (final item in section.items) _DrawerItem(icon: item.icon, label: item.title, danger: item.danger, onTap: () => _navigate(context, item.route))],
                    ),
                  ],
                ],
              ),
            ),
            Divider(height: 1, color: context.customThemeColors.borderColor),
            _DrawerItem(
              icon: Icons.logout_rounded,
              label: context.local.logout,
              danger: true,
              onTap: () => confirmSignOut(context, beforeSignOut: () => Navigator.of(context).pop()),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
          ],
        ),
      ),
    );
  }

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop();
    context.go(route);
  }
}

/// Avatar, name and email; tapping it opens the profile screen.
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.user, required this.onTap});

  final UserEntity? user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final roleLabel = switch (user?.role) {
      'manager' => context.local.roleManager,
      'acting_manager' => context.local.roleActingManager,
      _ => context.local.roleMember,
    };

    return Padding(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: context.local.profile,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                child: Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  child: Row(
                    children: [
                      AppUserAvatar(name: user?.name ?? '', photoUrl: user?.photoUrl, radius: 28),
                      const SizedBox(width: Dimensions.paddingSizeDefault),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? context.local.roleMember,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.sfProRoundedBold.copyWith(color: colors.textPrimaryColor, fontSize: Dimensions.fontSizeLarge),
                            ),
                            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                            Text(
                              user?.email ?? roleLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor, fontSize: Dimensions.fontSizeSmall),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: colors.textHintColor),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(tooltip: MaterialLocalizations.of(context).closeButtonTooltip, onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
        ],
      ),
    );
  }
}

/// A category's entries in one rounded card, divided by thin lines.
class _DrawerCard extends StatelessWidget {
  const _DrawerCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    // A Material, so the entries' ink and splashes show over the card's color.
    return Material(
      color: colors.cardBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge), side: BorderSide(color: Colors.transparent)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) Divider(height: 1, indent: Dimensions.paddingSizeLarge, endIndent: Dimensions.paddingSizeLarge, color: colors.borderColor),
            child,
          ],
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({required this.icon, required this.label, required this.onTap, this.danger = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? context.customThemeColors.errorColor : context.customThemeColors.textPrimaryColor;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(color: color)),
      trailing: Icon(Icons.chevron_right_rounded, color: context.customThemeColors.textHintColor),
      onTap: onTap,
    );
  }
}
