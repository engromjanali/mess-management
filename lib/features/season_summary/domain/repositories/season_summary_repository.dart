import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_overall_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';

/// Season summary repository contract (abstraction in the domain layer).
abstract class SeasonSummaryRepository {
  /// The signed-in user's own summary of their current season.
  ResultFuture<SeasonSummaryEntity> getMySummary();

  /// Manager only: season-wide totals and every member's balance.
  ResultFuture<SeasonOverallEntity> getOverall();

  /// Manager only: one member's summary ([memberId] is a membership id).
  ResultFuture<SeasonSummaryEntity> getMemberSummary(String memberId);
}
