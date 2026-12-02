import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_overall_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/repositories/season_summary_repository.dart';

/// Manager only: loads the season-wide totals and every member's balance.
@lazySingleton
class GetSeasonOverallUseCase implements UseCase<SeasonOverallEntity, NoParams> {
  GetSeasonOverallUseCase(this._repository);

  final SeasonSummaryRepository _repository;

  @override
  ResultFuture<SeasonOverallEntity> call(NoParams params) => _repository.getOverall();
}
