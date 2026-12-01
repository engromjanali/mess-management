import 'package:equatable/equatable.dart';

/// A member of the season that meals can be recorded against.
///
/// [active] is false for someone who left but still has meals this season:
/// their records stay listed, but new meals can't be added for them.
class MealMemberEntity extends Equatable {
  final String? photoUrl;
  final String id;
  final String name;
  final bool active;

  const MealMemberEntity({required this.id, required this.name, this.active = true, this.photoUrl});

  @override
  List<Object?> get props => [photoUrl, id, name, active];
}

/// One member's meal record for a single day (breakfast / lunch / dinner).
///
/// The admin-facing counterpart to [MealEntity]: it carries the owning
/// [memberId] so a single flat list can hold every member's days.
class MemberMealEntity extends Equatable {
  final String memberId;
  final DateTime date;
  final double breakfast;
  final double lunch;
  final double dinner;

  const MemberMealEntity({required this.memberId, required this.date, this.breakfast = 0, this.lunch = 0, this.dinner = 0});

  double get total => breakfast + lunch + dinner;

  /// Whether this record falls on the same calendar day as [other].
  bool sameDay(DateTime other) => date.year == other.year && date.month == other.month && date.day == other.day;

  @override
  List<Object?> get props => [memberId, date, breakfast, lunch, dinner];
}

/// Which records the server returns for the admin meal-management view: an
/// optional [memberId] and/or [date]. `null` leaves that dimension unfiltered.
class MealAdminFilter extends Equatable {
  final String? memberId;
  final DateTime? date;

  const MealAdminFilter({this.memberId, this.date});

  static const empty = MealAdminFilter();

  MealAdminFilter copyWith({String? memberId, DateTime? date, bool clearMember = false, bool clearDate = false}) =>
      MealAdminFilter(memberId: clearMember ? null : (memberId ?? this.memberId), date: clearDate ? null : (date ?? this.date));

  @override
  List<Object?> get props => [memberId, date];
}

/// Aggregated data for the admin meal-management view: the roster of members,
/// the shared meal rate and the per-member day records matching the
/// [MealAdminFilter] they were loaded with.
class MealAdminEntity extends Equatable {
  final List<MealMemberEntity> members;
  final double mealRate;
  final List<MemberMealEntity> entries;
  final MealMutationEntity? mutation;

  const MealAdminEntity({required this.members, required this.mealRate, required this.entries, this.mutation});

  /// Members new meals can be added for.
  List<MealMemberEntity> get activeMembers => members.where((m) => m.active).toList();

  /// Display name for [memberId], or `Unknown` if it isn't on the roster.
  String memberName(String memberId) => members
      .firstWhere(
        (m) => m.id == memberId,
        orElse: () => const MealMemberEntity(id: '', name: 'Unknown'),
      )
      .name;

  /// Photo URL for [memberId], or null if it isn't on the roster.
  String? memberPhoto(String memberId) => members
      .firstWhere(
        (m) => m.id == memberId,
        orElse: () => const MealMemberEntity(id: '', name: 'Unknown'),
      )
      .photoUrl;

  @override
  List<Object?> get props => [members, mealRate, entries, mutation];
}

class MealMutationEntity extends Equatable {
  final String action;
  final int createdCount;
  final int updatedCount;

  const MealMutationEntity({required this.action, required this.createdCount, required this.updatedCount});

  @override
  List<Object?> get props => [action, createdCount, updatedCount];
}
