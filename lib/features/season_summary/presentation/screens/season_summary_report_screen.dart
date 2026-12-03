import 'dart:async';

import 'package:flutter/foundation.dart';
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
import 'package:mess_pilot/features/season_summary/presentation/helpers/summary_file_share.dart';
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

/// The header action whose export is running.
enum _Export { download, share }

class _ReportViewState extends State<_ReportView> {
  final _boundaryKey = GlobalKey();
  _Export? _running;
  ({int page, int total})? _progress;

  /// The last built PDF and what it was built from, so Share after Download is instant.
  ({Object source, Uint8List bytes})? _cache;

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
            _action(state, ready, _Export.download, local.summaryDownload, Icons.download_rounded, _iconColor(context, context.customThemeColors.primaryColor)),
            _action(state, ready, _Export.share, local.summaryShare, Icons.share_rounded, _iconColor(context, context.customThemeColors.infoColor)),
            const SizedBox(width: Dimensions.paddingSizeDefault),
          ],
          // A stack, so showing the progress never moves the report that is being captured.
          body: Stack(
            children: [
              Positioned.fill(child: _body(context, state, ready)),
              if (_running != null) Positioned(top: 0, left: 0, right: 0, child: _ProgressBanner(progress: _progress)),
            ],
          ),
        );
      },
    );
  }

  /// A header button that turns into a spinner while its own export runs; both are disabled meanwhile.
  Widget _action(SeasonSummaryState state, bool ready, _Export action, String tooltip, IconData icon, Color color) => IconButton(
    tooltip: tooltip,
    iconSize: 20,
    style: IconButton.styleFrom(foregroundColor: color, disabledForegroundColor: _running == action ? color : color.withAlpha(100), minimumSize: const Size.square(36), padding: EdgeInsets.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
    icon: _running == action ? Builder(builder: (context) => SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: IconTheme.of(context).color, semanticsLabel: context.local.loading))) : Icon(icon),
    onPressed: ready && _running == null ? () => _run(state, action) : null,
  );

  /// Darkens [color] in the light theme, so a bare icon stays readable on the tinted title bar.
  Color _iconColor(BuildContext context, Color color) => context.theme.brightness == Brightness.light ? Color.alphaBlend(Colors.black38, color) : color;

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

  Future<void> _run(SeasonSummaryState state, _Export action) async {
    final boundary = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    final summary = state.summary;
    if (_running != null || boundary == null || summary == null) return;
    // Anything that changes how the report looks makes the cached PDF stale.
    final source = (state, Localizations.localeOf(context));
    setState(() => _running = action);
    var built = false;
    try {
      var pdf = _cache?.source == source ? _cache?.bytes : null;
      if (pdf == null) {
        await _painted();
        if (!mounted) return;
        pdf = await SummaryPdfExporter.build(boundary, onProgress: _showProgress);
        _cache = (source: source, bytes: pdf);
      }
      if (!mounted) return;
      built = true;
      await _deliver(pdf, action, filename: 'season-summary-${summary.seasonName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')}.pdf');
    } on TimeoutException {
      if (mounted) context.showErrorSnackBar(context.local.summaryExportTimeout);
    } catch (error, stackTrace) {
      // Leaving the page mid-export ends it; there is nobody left to tell.
      if (!mounted) return;
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stackTrace, library: 'season summary export'));
      context.showErrorSnackBar(built ? context.local.summaryDeliveryFailed : context.local.summaryExportFailed);
    } finally {
      if (mounted) {
        setState(() {
          _running = null;
          _progress = null;
        });
      }
    }
  }

  Future<void> _deliver(Uint8List pdf, _Export action, {required String filename}) async {
    if (action == _Export.share) {
      final result = await SummaryPdfExporter.share(pdf, filename: filename);
      if (!mounted) return;
      switch (result) {
        case SummaryShareResult.shared || SummaryShareResult.cancelled:
          break;
        case SummaryShareResult.needsTap:
          // The PDF is cached now, so the next tap opens the sheet at once.
          context.showSuccessSnackBar(context.local.summaryShareTapAgain);
        case SummaryShareResult.unsupported:
          await SummaryPdfExporter.download(pdf, filename: filename);
          if (mounted) context.showErrorSnackBar(context.local.summaryShareUnsupported);
      }
      return;
    }
    final path = await SummaryPdfExporter.download(pdf, filename: filename);
    if (!mounted) return;
    if (path != null) {
      context.showSuccessSnackBar(context.local.summarySaved(path));
    } else if (kIsWeb) {
      // The browser saves the file without any sign on the page.
      context.showSuccessSnackBar(context.local.summaryDownloadStarted);
    }
  }

  Future<void> _showProgress(int page, int total) async {
    if (!mounted) return;
    setState(() => _progress = (page: page, total: total));
    await _painted();
  }

  /// Waits until the latest state is on screen, before work that may hold up the UI thread.
  Future<void> _painted() async {
    // A hidden window draws no frames, so don't wait for one forever.
    await WidgetsBinding.instance.endOfFrame.timeout(const Duration(seconds: 1), onTimeout: () {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

class _ProgressBanner extends StatelessWidget {
  const _ProgressBanner({required this.progress});

  final ({int page, int total})? progress;

  @override
  Widget build(BuildContext context) {
    final current = progress;
    return Material(
      color: context.customThemeColors.surfaceColor,
      elevation: 2,
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(value: current == null ? null : (current.page - 1) / current.total),
            Padding(
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              child: Text(current == null ? context.local.loading : context.local.summaryPreparingPage(current.page, current.total), textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}
