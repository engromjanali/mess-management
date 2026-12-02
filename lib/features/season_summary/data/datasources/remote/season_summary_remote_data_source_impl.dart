import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/features/season_summary/data/datasources/interfaces/season_summary_data_source.dart';
import 'package:mess_pilot/features/season_summary/data/models/season_overall_model.dart';
import 'package:mess_pilot/features/season_summary/data/models/season_summary_model.dart';

/// Season summary data source backed by the Django API (current season only).
@LazySingleton(as: SeasonSummaryDataSource)
class SeasonSummaryRemoteDataSourceImpl implements SeasonSummaryDataSource {
  SeasonSummaryRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<SeasonSummaryModel> getMySummary() async {
    final response = await _apiClient.get<Map<String, dynamic>>(AppConstants.mySeasonSummaryEndpoint);
    return SeasonSummaryModel(response.data ?? const {});
  }

  @override
  Future<SeasonOverallModel> getOverall() async {
    final response = await _apiClient.get<Map<String, dynamic>>(AppConstants.adminSeasonSummaryEndpoint);
    return SeasonOverallModel(response.data ?? const {});
  }

  @override
  Future<SeasonSummaryModel> getMemberSummary(String memberId) async {
    final response = await _apiClient.get<Map<String, dynamic>>('${AppConstants.adminSeasonSummaryEndpoint}/members/$memberId');
    return SeasonSummaryModel(response.data ?? const {});
  }
}
