import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/errors/exceptions.dart';
import 'package:mess_pilot/core/errors/failures.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/domain/repositories/meal_admin_repository.dart';
import 'package:mess_pilot/features/meal/data/datasources/interfaces/meal_admin_data_source.dart';

/// Concrete [MealAdminRepository] in the data layer.
@LazySingleton(as: MealAdminRepository)
class MealAdminRepositoryImpl implements MealAdminRepository {
  final MealAdminDataSource _dataSource;

  MealAdminRepositoryImpl(this._dataSource);

  @override
  ResultFuture<MealAdminEntity> getAdminData(MealAdminFilter filter) => _guard(() => _dataSource.getAdminData(filter));

  @override
  ResultFuture<MealAdminEntity> addMealsForDay({required DateTime date, required List<MemberMealEntity> meals, required MealAdminFilter filter}) => _guard(() => _dataSource.addMealsForDay(date: date, meals: meals, filter: filter));

  @override
  ResultFuture<MealAdminEntity> applyMealRequests({required DateTime date, required List<String> requestIds, required List<MemberMealEntity> meals, required MealAdminFilter filter}) =>
      _guard(() => _dataSource.applyMealRequests(date: date, requestIds: requestIds, meals: meals, filter: filter));

  @override
  ResultFuture<MealAdminEntity> updateMemberMeal({required String memberId, required DateTime date, required double breakfast, required double lunch, required double dinner, required MealAdminFilter filter}) =>
      _guard(() => _dataSource.updateMemberMeal(memberId: memberId, date: date, breakfast: breakfast, lunch: lunch, dinner: dinner, filter: filter));

  @override
  ResultFuture<MealAdminEntity> deleteMemberMeal({required String memberId, required DateTime date, required MealAdminFilter filter}) => _guard(() => _dataSource.deleteMemberMeal(memberId: memberId, date: date, filter: filter));

  /// Shared try/catch that maps data-layer exceptions to domain failures.
  ResultFuture<MealAdminEntity> _guard(Future<dynamic> Function() action) async {
    try {
      final model = await action();
      return Result.success(data: model.toEntity());
    } on NoInternetException catch (e) {
      return Result.failure(error: NetworkFailure(message: e.message));
    } on RequestTimeoutException catch (e) {
      return Result.failure(error: NetworkFailure(message: e.message));
    } on NetworkException catch (e) {
      return Result.failure(error: NetworkFailure(message: e.message));
    } on ServerException catch (e) {
      return Result.failure(
        error: ServerFailure(message: e.message, statusCode: e.statusCode),
      );
    } catch (e) {
      return Result.failure(error: ServerFailure(message: 'An unexpected error occurred: ${e.toString()}'));
    }
  }
}
