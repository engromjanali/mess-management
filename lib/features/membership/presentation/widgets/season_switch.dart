import 'package:mess_pilot/core/notifications/section_refresh.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';

/// Call after the season in use has been saved: reloads the signed-in user and
/// tells them which mess and season they are on now.
Future<void> announceSeasonSwitch(BuildContext context, {required String messName, required String seasonName}) async {
  await context.read<AuthBloc>().refreshProfile();
  // Tabs that stay alive still show the previous season.
  SectionRefresh.instance.requestAll();
  if (context.mounted) context.showSuccessSnackBar(context.local.switchedMembership(messName, seasonName));
}
