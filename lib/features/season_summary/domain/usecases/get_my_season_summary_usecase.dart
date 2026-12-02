import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/repositories/season_summary_repository.dart';

/// Loads the signed-in user's own season summary.
@lazySingleton
class GetMySeasonSummaryUseCase implements UseCase<SeasonSummaryEntity, NoParams> {
  GetMySeasonSummaryUseCase(this._repository);

  final SeasonSummaryRepository _repository;

  @override
  ResultFuture<SeasonSummaryEntity> call(NoParams params) => _repository.getMySummary();
}
