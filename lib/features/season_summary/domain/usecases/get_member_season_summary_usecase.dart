import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/repositories/season_summary_repository.dart';

/// Manager only: loads one member's season summary (the param is a membership id).
@lazySingleton
class GetMemberSeasonSummaryUseCase implements UseCase<SeasonSummaryEntity, String> {
  GetMemberSeasonSummaryUseCase(this._repository);

  final SeasonSummaryRepository _repository;

  @override
  ResultFuture<SeasonSummaryEntity> call(String memberId) => _repository.getMemberSummary(memberId);
}
