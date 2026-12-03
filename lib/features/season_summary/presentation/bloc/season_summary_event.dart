import 'dart:async';

import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';

/// Season summary events.
sealed class SeasonSummaryEvent {
  const SeasonSummaryEvent();
}

/// Loads the totals (first load and pull-to-refresh). Opened details reload too.
class SeasonSummaryLoaded extends SeasonSummaryEvent {
  const SeasonSummaryLoaded({this.done});

  /// Completed once loading ends, so pull-to-refresh knows when to stop spinning.
  final Completer<void>? done;
}

/// Loads one section's records, only when the user opens it.
class SeasonSummaryDetailRequested extends SeasonSummaryEvent {
  const SeasonSummaryDetailRequested(this.section);

  final SummarySection section;
}

/// Loads the totals, then the records of every section in [sections], for the report.
class SeasonSummaryReportRequested extends SeasonSummaryEvent {
  const SeasonSummaryReportRequested(this.sections);

  final Set<SummarySection> sections;
}
