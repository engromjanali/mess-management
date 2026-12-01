import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/domain/repositories/meal_admin_repository.dart';

class UpdateMemberMealParams extends Equatable {
  final String memberId;
  final DateTime date;
  final double breakfast;
  final double lunch;
  final double dinner;
  final MealAdminFilter filter;

  const UpdateMemberMealParams({required this.memberId, required this.date, required this.breakfast, required this.lunch, required this.dinner, required this.filter});

  @override
  List<Object?> get props => [memberId, date, breakfast, lunch, dinner, filter];
}

@lazySingleton
class UpdateMemberMealUseCase implements UseCase<MealAdminEntity, UpdateMemberMealParams> {
  final MealAdminRepository _repository;

  UpdateMemberMealUseCase(this._repository);

  @override
  ResultFuture<MealAdminEntity> call(UpdateMemberMealParams params) {
    return _repository.updateMemberMeal(memberId: params.memberId, date: params.date, breakfast: params.breakfast, lunch: params.lunch, dinner: params.dinner, filter: params.filter);
  }
}
