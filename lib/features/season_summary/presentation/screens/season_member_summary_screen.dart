import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/auth_ready_builder.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_event.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_export_button.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_member_content.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_scaffold.dart';

/// Manager only: one member's season summary, opened from the overview list.
class SeasonMemberSummaryScreen extends StatelessWidget {
  const SeasonMemberSummaryScreen({required this.memberId, super.key});

  final String memberId;

  @override
  Widget build(BuildContext context) {
    return AuthReadyBuilder(
      builder: (context) => BlocProvider<SeasonSummaryBloc>(
        create: (_) => getIt<SeasonSummaryBloc>(param1: memberId)..add(const SeasonSummaryLoaded()),
        child: Builder(
          builder: (context) => SummaryScaffold(
            title: context.local.seasonSummary,
            leading: const BackButton(),
            actions: [IconButton(tooltip: context.local.refresh, icon: const Icon(Icons.refresh_rounded), onPressed: () => context.read<SeasonSummaryBloc>().add(const SeasonSummaryLoaded()))],
            body: const SummaryMemberContent(),
            floatingActionButton: const SummaryExportButton(),
          ),
        ),
      ),
    );
  }
}
