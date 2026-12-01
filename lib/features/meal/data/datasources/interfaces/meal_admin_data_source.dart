import 'package:mess_pilot/features/meal/data/models/meal_admin_model.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';

/// Contract for any source that can provide & mutate admin meal data. Every
/// call takes the [MealAdminFilter] its returned records must match, so the
/// response always describes what the screen shows.
abstract class MealAdminDataSource {
  /// The roster, rate and the records matching [filter] (filtered by the server).
  Future<MealAdminModel> getAdminData(MealAdminFilter filter);

  /// Adds [meals] on [date] in one action; fails if that day already has meals.
  Future<MealAdminModel> addMealsForDay({required DateTime date, required List<MemberMealEntity> meals, required MealAdminFilter filter});

  /// Applies reviewed requests in one action, updating existing day records.
  Future<MealAdminModel> applyMealRequests({required DateTime date, required List<String> requestIds, required List<MemberMealEntity> meals, required MealAdminFilter filter});

  Future<MealAdminModel> updateMemberMeal({required String memberId, required DateTime date, required double breakfast, required double lunch, required double dinner, required MealAdminFilter filter});

  Future<MealAdminModel> deleteMemberMeal({required String memberId, required DateTime date, required MealAdminFilter filter});
}
