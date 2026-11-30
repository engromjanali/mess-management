import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';

/// Admin meal-management repository contract (domain abstraction).
///
/// Lets a manager record, edit and remove meals for any member on any date.
abstract class MealAdminRepository {
  /// Loads the member roster, meal rate and the per-member day records
  /// matching [filter].
  ResultFuture<MealAdminEntity> getAdminData(MealAdminFilter filter);

  /// Adds [meals] (one per member) on [date], a day with no meals yet — all
  /// or none — returning the refreshed admin data.
  ResultFuture<MealAdminEntity> addMealsForDay({required DateTime date, required List<MemberMealEntity> meals, required MealAdminFilter filter});

  /// Applies reviewed meal requests, upserting the selected members' records.
  ResultFuture<MealAdminEntity> applyMealRequests({required DateTime date, required List<String> requestIds, required List<MemberMealEntity> meals, required MealAdminFilter filter});

  /// Updates the existing meal counts for [memberId] on [date], returning
  /// the refreshed admin data.
  ResultFuture<MealAdminEntity> updateMemberMeal({required String memberId, required DateTime date, required double breakfast, required double lunch, required double dinner, required MealAdminFilter filter});

  /// Removes the record for [memberId] on [date], returning refreshed data.
  ResultFuture<MealAdminEntity> deleteMemberMeal({required String memberId, required DateTime date, required MealAdminFilter filter});
}
