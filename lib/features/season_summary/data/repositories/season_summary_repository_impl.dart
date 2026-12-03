import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/errors/exceptions.dart';
import 'package:mess_pilot/core/errors/failures.dart';
import 'package:mess_pilot/features/season_summary/data/datasources/interfaces/season_summary_data_source.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_overall_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/repositories/season_summary_repository.dart';

/// Concrete [SeasonSummaryRepository] in the data layer.
@LazySingleton(as: SeasonSummaryRepository)
class SeasonSummaryRepositoryImpl implements SeasonSummaryRepository {
  SeasonSummaryRepositoryImpl(this._dataSource);

  final SeasonSummaryDataSource _dataSource;

  @override
  ResultFuture<SeasonSummaryEntity> getMySummary() => _guard(() async => (await _dataSource.getMySummary()).toEntity());

  @override
  ResultFuture<SeasonOverallEntity> getOverall() => _guard(() async => (await _dataSource.getOverall()).toEntity());

  @override
  ResultFuture<SeasonSummaryEntity> getMemberSummary(String memberId) => _guard(() async => (await _dataSource.getMemberSummary(memberId)).toEntity());

  /// Maps data-layer exceptions to domain failures.
  ResultFuture<T> _guard<T>(Future<T> Function() action) async {
    try {
      return Result.success(data: await action());
    } on ServerException catch (e) {
      return Result.failure(error: ServerFailure(message: e.message, statusCode: e.statusCode));
    } catch (e) {
      return Result.failure(error: ServerFailure(message: 'An unexpected error occurred: ${e.toString()}'));
    }
  }
}
