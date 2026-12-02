import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/app_dialog.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';

/// One entry of the profile menu.
class ProfileMenuItem {
  const ProfileMenuItem({required this.icon, required this.title, required this.subtitle, required this.route, this.danger = false});

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  /// Shown in the error color (e.g. Delete account).
  final bool danger;
}

/// A titled group of [ProfileMenuItem]s.
class ProfileMenuSection {
  const ProfileMenuSection({required this.title, required this.items});

  final String title;
  final List<ProfileMenuItem> items;
}

/// The profile menu grouped by category, shared by the phone profile screen and
/// the desktop profile drawer so both offer the same features. The main
/// sections (Home, Meals, Deposits, Cost) live in the bottom / top bar instead.
/// Sign out follows the list; see [confirmSignOut].
///
/// [deletionScheduledFor] (the user asked to delete their account) shows the
/// date on the Delete account entry.
List<ProfileMenuSection> profileMenuSections(BuildContext context, {required bool canManage, DateTime? deletionScheduledFor}) => [
  ProfileMenuSection(title: context.local.menuSectionAccount, items: [
    ProfileMenuItem(icon: Icons.edit_outlined, title: context.local.editProfile, subtitle: context.local.editProfileSubtitle, route: AppRoutes.editProfile),
    ProfileMenuItem(icon: Icons.notifications_active_outlined, title: context.local.uiNotifications, subtitle: context.local.notificationInboxSubtitle, route: AppRoutes.notifications),
    ProfileMenuItem(icon: Icons.settings_outlined, title: context.local.settings, subtitle: context.local.settingsSubtitle, route: AppRoutes.settings),
    ProfileMenuItem(
      icon: Icons.delete_forever_outlined,
      title: context.local.deleteAccount,
      subtitle: deletionScheduledFor == null
          ? context.local.deleteAccountSubtitle
          : context.local.deletionScheduledBanner(DateFormat.yMMMd('en_US').format(deletionScheduledFor)),
      route: AppRoutes.deleteAccount,
      danger: true,
    ),
  ]),
  ProfileMenuSection(title: context.local.menuSectionMess, items: [
    ProfileMenuItem(icon: Icons.home_work_outlined, title: context.local.mess, subtitle: context.local.messSubtitle, route: AppRoutes.messDetails),
    // Everyone has memberships; managers also see the mess side there.
    ProfileMenuItem(icon: Icons.manage_accounts_rounded, title: context.local.membership, subtitle: context.local.membershipSubtitle, route: AppRoutes.manageMembership),
    if (canManage) ProfileMenuItem(icon: Icons.event_repeat_rounded, title: context.local.seasonManagement, subtitle: context.local.seasonManagementSubtitle, route: AppRoutes.seasons),
    ProfileMenuItem(icon: Icons.summarize_outlined, title: context.local.seasonSummary, subtitle: context.local.seasonSummarySubtitle, route: AppRoutes.seasonSummary),
    ProfileMenuItem(icon: Icons.savings_outlined, title: context.local.fund, subtitle: context.local.fundSubtitle, route: AppRoutes.funds),
  ]),
  ProfileMenuSection(title: context.local.menuSectionCommunity, items: [
    ProfileMenuItem(icon: Icons.campaign_outlined, title: context.local.notices, subtitle: context.local.noticesSubtitle, route: AppRoutes.notices),
    ProfileMenuItem(icon: Icons.poll_outlined, title: context.local.pollPolls, subtitle: context.local.pollSubtitle, route: AppRoutes.polls),
  ]),
  ProfileMenuSection(title: context.local.menuSectionSupport, items: [
    ProfileMenuItem(icon: Icons.help_outline_rounded, title: context.local.faq, subtitle: context.local.faqSubtitle, route: AppRoutes.faq),
    ProfileMenuItem(icon: Icons.support_agent_rounded, title: context.local.support, subtitle: context.local.supportSubtitle, route: AppRoutes.support),
    ProfileMenuItem(icon: Icons.feedback_outlined, title: context.local.feedbackTitle, subtitle: context.local.feedbackSubtitle, route: AppRoutes.feedback),
  ]),
  ProfileMenuSection(title: context.local.menuSectionLegal, items: [
    ProfileMenuItem(icon: Icons.privacy_tip_outlined, title: context.local.privacyPolicy, subtitle: context.local.privacyPolicySubtitle, route: AppRoutes.privacyPolicy),
    ProfileMenuItem(icon: Icons.gavel_rounded, title: context.local.termsAndConditions, subtitle: context.local.termsSubtitle, route: AppRoutes.termsAndConditions),
  ]),
];

/// Asks to confirm, then signs out and opens the login screen. [beforeSignOut]
/// runs once confirmed (e.g. to close the drawer).
Future<void> confirmSignOut(BuildContext context, {VoidCallback? beforeSignOut}) async {
  final authBloc = context.read<AuthBloc>();
  final confirmed = await showAppConfirmDialog(
    context,
    title: context.local.logout,
    message: context.local.logoutConfirm,
    confirmLabel: context.local.logout,
    icon: Icons.logout_rounded,
    tone: AppDialogTone.warning,
  );
  if (!confirmed || !context.mounted) return;
  beforeSignOut?.call();
  authBloc.add(const AuthEvent.logoutRequested());
  resetToLogin();
}
