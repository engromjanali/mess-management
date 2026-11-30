import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/domain/repositories/meal_admin_repository.dart';

/// Parameters for [AddMealsForDayUseCase].
class AddMealsForDayParams extends Equatable {
  final DateTime date;
  final List<MemberMealEntity> meals;
  final MealAdminFilter filter;

  const AddMealsForDayParams({required this.date, required this.meals, required this.filter});

  @override
  List<Object?> get props => [date, meals, filter];
}

/// Adds a day's meals for the given members in one all-or-nothing action.
@lazySingleton
class AddMealsForDayUseCase implements UseCase<MealAdminEntity, AddMealsForDayParams> {
  final MealAdminRepository _repository;

  AddMealsForDayUseCase(this._repository);

  @override
  ResultFuture<MealAdminEntity> call(AddMealsForDayParams params) {
    return _repository.addMealsForDay(date: params.date, meals: params.meals, filter: params.filter);
  }
}
