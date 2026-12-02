import 'package:equatable/equatable.dart';

/// The member a season summary is about.
class SummaryMemberEntity extends Equatable {
  const SummaryMemberEntity({required this.id, required this.name, required this.role, required this.joinedAt, required this.active, this.photoUrl});

  final String id;
  final String name;
  final String? photoUrl;

  /// `manager`, `acting_manager` or `member`.
  final String role;
  final DateTime? joinedAt;
  final bool active;

  @override
  List<Object?> get props => [id, name, photoUrl, role, joinedAt, active];
}

/// One member's totals for the season, computed by the server.
class SummaryTotalsEntity extends Equatable {
  const SummaryTotalsEntity({
    required this.meals,
    required this.mealDays,
    required this.mealRate,
    required this.mealCost,
    required this.depositCredit,
    required this.depositDebit,
    required this.depositNet,
    required this.shoppingTotal,
    required this.shoppingEntries,
    required this.remaining,
  });

  final double meals;
  final int mealDays;
  final double mealRate;
  final double mealCost;
  final double depositCredit;
  final double depositDebit;
  final double depositNet;
  final double shoppingTotal;
  final int shoppingEntries;

  /// Net deposits minus the meal cost; negative means the member owes the mess.
  final double remaining;

  @override
  List<Object?> get props => [meals, mealDays, mealRate, mealCost, depositCredit, depositDebit, depositNet, shoppingTotal, shoppingEntries, remaining];
}

/// A member's summary of the current season: who and where, plus the totals.
/// Records (meals, deposits, shopping) are loaded separately, on demand.
class SeasonSummaryEntity extends Equatable {
  const SeasonSummaryEntity({
    required this.seasonName,
    required this.seasonStart,
    required this.seasonEnd,
    required this.seasonStatus,
    required this.messName,
    required this.messAddress,
    required this.member,
    required this.totals,
  });

  final String seasonName;
  final DateTime? seasonStart;
  final DateTime? seasonEnd;

  /// `running`, `ended` or `disabled`.
  final String seasonStatus;
  final String messName;
  final String messAddress;

  /// Null for leadership without a personal membership in this season.
  final SummaryMemberEntity? member;
  final SummaryTotalsEntity totals;

  @override
  List<Object?> get props => [seasonName, seasonStart, seasonEnd, seasonStatus, messName, messAddress, member, totals];
}
