import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_include_picker.dart';

/// The header's "Export" button: asks what to include, then opens the report preview.
class SummaryExportButton extends StatelessWidget {
  const SummaryExportButton({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SeasonSummaryBloc>();
    return BlocBuilder<SeasonSummaryBloc, SeasonSummaryState>(
      buildWhen: (prev, curr) => (prev.summary == null) != (curr.summary == null),
      builder: (context, state) {
        if (state.summary == null) return const SizedBox.shrink();
        final color = context.customThemeColors.primaryColor;
        return Padding(
          padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeDefault),
          child: IconButton(
            tooltip: context.local.summaryExport,
            iconSize: 20,
            // Darkened in the light theme, so the bare icon stays readable on the tinted title bar.
            style: IconButton.styleFrom(foregroundColor: context.theme.brightness == Brightness.light ? Color.alphaBlend(Colors.black38, color) : color, minimumSize: const Size.square(36), padding: EdgeInsets.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () async {
              final sections = await SummaryIncludePicker.show(context);
              if (sections == null || !context.mounted) return;
              unawaited(context.push(AppRoutes.seasonReportFor(memberId: bloc.memberId, include: sections.map((section) => section.name))));
            },
          ),
        );
      },
    );
  }
}
