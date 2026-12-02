import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_include_picker.dart';

/// Floating "Export" button: asks what to include, then opens the report preview.
class SummaryExportButton extends StatelessWidget {
  const SummaryExportButton({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SeasonSummaryBloc>();
    return BlocBuilder<SeasonSummaryBloc, SeasonSummaryState>(
      buildWhen: (prev, curr) => (prev.summary == null) != (curr.summary == null),
      builder: (context, state) {
        if (state.summary == null) return const SizedBox.shrink();
        return FloatingActionButton.extended(
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(context.local.summaryExport),
          onPressed: () async {
            final sections = await SummaryIncludePicker.show(context);
            if (sections == null || !context.mounted) return;
            unawaited(context.push(AppRoutes.seasonReportFor(memberId: bloc.memberId, include: sections.map((section) => section.name))));
          },
        );
      },
    );
  }
}
