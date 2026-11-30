import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/domain/repositories/meal_admin_repository.dart';

/// Loads the admin meal-management data (members, rate, and the records
/// matching a [MealAdminFilter]).
@lazySingleton
class GetMealAdminDataUseCase implements UseCase<MealAdminEntity, MealAdminFilter> {
  final MealAdminRepository _repository;

  GetMealAdminDataUseCase(this._repository);

  @override
  ResultFuture<MealAdminEntity> call(MealAdminFilter params) {
    return _repository.getAdminData(params);
  }
}
