import 'package:mess_pilot/features/season_summary/data/models/season_overall_model.dart';
import 'package:mess_pilot/features/season_summary/data/models/season_summary_model.dart';

/// Contract for any source that can provide season summaries.
abstract class SeasonSummaryDataSource {
  /// The signed-in user's own summary of their current season.
  Future<SeasonSummaryModel> getMySummary();

  /// Manager only: season-wide totals and every member's balance.
  Future<SeasonOverallModel> getOverall();

  /// Manager only: one member's summary ([memberId] is a membership id).
  Future<SeasonSummaryModel> getMemberSummary(String memberId);
}
