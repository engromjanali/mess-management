import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/core/widgets/auth_ready_builder.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_event.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';
import 'package:mess_pilot/features/season_summary/presentation/helpers/summary_pdf_exporter.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_report.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_scaffold.dart';

/// PDF preview of a season summary, with Download and Share.
///
/// It loads everything itself from [memberId] (null: the signed-in user's own
/// summary) and [sections], so the page also works when opened from its URL.
class SeasonSummaryReportScreen extends StatelessWidget {
  const SeasonSummaryReportScreen({required this.memberId, required this.sections, super.key});

  final String? memberId;
  final Set<SummarySection> sections;

  @override
  Widget build(BuildContext context) {
    return AuthReadyBuilder(
      builder: (context) => BlocProvider<SeasonSummaryBloc>(
        create: (_) => getIt<SeasonSummaryBloc>(param1: memberId)..add(SeasonSummaryReportRequested(sections)),
        child: _ReportView(sections: sections),
      ),
    );
  }
}

class _ReportView extends StatefulWidget {
  const _ReportView({required this.sections});

  final Set<SummarySection> sections;

  @override
  State<_ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<_ReportView> {
  final _boundaryKey = GlobalKey();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final local = context.local;
    return BlocBuilder<SeasonSummaryBloc, SeasonSummaryState>(
      builder: (context, state) {
        final ready = state.summary != null && widget.sections.every((section) => _status(state, section) == SummaryLoadStatus.loaded);
        return SummaryScaffold(
          title: local.seasonSummary,
          leading: const BackButton(),
          actions: [
            IconButton(tooltip: local.summaryDownload, icon: const Icon(Icons.download_rounded), onPressed: ready && !_busy ? () => _run(state, download: true) : null),
            IconButton(tooltip: local.summaryShare, icon: const Icon(Icons.share_outlined), onPressed: ready && !_busy ? () => _run(state, download: false) : null),
          ],
          body: _body(context, state, ready),
        );
      },
    );
  }

  Widget _body(BuildContext context, SeasonSummaryState state, bool ready) {
    final failure = _failure(state);
    if (failure != null) return AppErrorState(error: failure, onRetry: () => context.read<SeasonSummaryBloc>().add(SeasonSummaryReportRequested(widget.sections)));
    final summary = state.summary;
    if (!ready || summary == null) return const Center(child: AppLoader());
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      child: Center(
        // Shrinks the fixed-width report on narrow screens; the export captures it at full size.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: RepaintBoundary(
            key: _boundaryKey,
            child: SummaryReport(
              summary: summary,
              meals: widget.sections.contains(SummarySection.meals) ? state.meals.items : const [],
              deposits: widget.sections.contains(SummarySection.deposits) ? state.deposits.items : const [],
              costs: widget.sections.contains(SummarySection.costs) ? state.costs.items : const [],
            ),
          ),
        ),
      ),
    );
  }

  SummaryLoadStatus _status(SeasonSummaryState state, SummarySection section) => switch (section) {
    SummarySection.meals => state.meals.status,
    SummarySection.deposits => state.deposits.status,
    SummarySection.costs => state.costs.status,
  };

  /// The first error of the summary or of a requested section, if any.
  Object? _failure(SeasonSummaryState state) {
    if (state.summary == null && state.status == SummaryLoadStatus.failed) return state.error ?? '';
    for (final section in widget.sections) {
      final detail = switch (section) {
        SummarySection.meals => state.meals,
        SummarySection.deposits => state.deposits,
        SummarySection.costs => state.costs,
      };
      if (detail.status == SummaryLoadStatus.failed) return detail.error ?? '';
    }
    return null;
  }

  Future<void> _run(SeasonSummaryState state, {required bool download}) async {
    final boundary = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    final summary = state.summary;
    if (boundary == null || summary == null) return;
    setState(() => _busy = true);
    try {
      final pdf = await SummaryPdfExporter.build(boundary);
      final filename = 'season-summary-${summary.seasonName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')}.pdf';
      if (download) {
        final path = await SummaryPdfExporter.download(pdf, filename: filename);
        if (path != null && mounted) context.showSuccessSnackBar(context.local.summarySaved(path));
      } else {
        await SummaryPdfExporter.share(pdf, filename: filename);
      }
    } catch (_) {
      if (mounted) context.showErrorSnackBar(context.local.actionFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
