import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/features/meal/data/datasources/interfaces/meal_admin_data_source.dart';
import 'package:mess_pilot/features/meal/data/models/meal_admin_model.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';

/// Manager meal APIs (`/api/v1/admin/meals`). Every call returns the full
/// admin payload, so the screen refreshes from the response.
@LazySingleton(as: MealAdminDataSource)
class MealAdminRemoteDataSourceImpl implements MealAdminDataSource {
  final ApiClient _apiClient;

  MealAdminRemoteDataSourceImpl(this._apiClient);

  @override
  Future<MealAdminModel> getAdminData(MealAdminFilter filter) async {
    final response = await _apiClient.get<Map<String, dynamic>>(AppConstants.adminMealsEndpoint, queryParameters: _query(filter));
    return MealAdminModel.fromJson(response.data!);
  }

  @override
  Future<MealAdminModel> addMealsForDay({required DateTime date, required List<MemberMealEntity> meals, required MealAdminFilter filter}) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      AppConstants.adminMealsBulkEndpoint,
      queryParameters: _query(filter),
      data: {
        'date': _date(date),
        'meals': [
          for (final meal in meals) {'member_id': int.parse(meal.memberId), 'breakfast': meal.breakfast, 'lunch': meal.lunch, 'dinner': meal.dinner},
        ],
      },
    );
    return MealAdminModel.fromJson(response.data!);
  }

  @override
  Future<MealAdminModel> applyMealRequests({required DateTime date, required List<String> requestIds, required List<MemberMealEntity> meals, required MealAdminFilter filter}) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      AppConstants.adminMealRequestsApplyEndpoint,
      queryParameters: _query(filter),
      data: {
        'date': _date(date),
        'request_ids': requestIds.map(int.parse).toList(),
        'meals': [
          for (final meal in meals)
            {'member_id': int.parse(meal.memberId), 'breakfast': meal.breakfast, 'lunch': meal.lunch, 'dinner': meal.dinner},
        ],
      },
    );
    return MealAdminModel.fromJson(response.data!);
  }

  @override
  Future<MealAdminModel> updateMemberMeal({required String memberId, required DateTime date, required double breakfast, required double lunch, required double dinner, required MealAdminFilter filter}) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      AppConstants.adminMealsEndpoint,
      queryParameters: _query(filter),
      data: {'member_id': int.parse(memberId), 'date': _date(date), 'breakfast': breakfast, 'lunch': lunch, 'dinner': dinner},
    );
    return MealAdminModel.fromJson(response.data!);
  }

  @override
  Future<MealAdminModel> deleteMemberMeal({required String memberId, required DateTime date, required MealAdminFilter filter}) async {
    final response = await _apiClient.delete<Map<String, dynamic>>(
      AppConstants.adminMealsEndpoint,
      queryParameters: _query(filter),
      data: {'member_id': int.parse(memberId), 'date': _date(date)},
    );
    return MealAdminModel.fromJson(response.data!);
  }

  /// The server-side filter as query parameters (omitted when unfiltered).
  Map<String, dynamic> _query(MealAdminFilter filter) => {if (filter.memberId != null) 'member_id': filter.memberId, if (filter.date != null) 'date': _date(filter.date!)};

  String _date(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
