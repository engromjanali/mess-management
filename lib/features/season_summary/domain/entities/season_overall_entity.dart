import 'package:equatable/equatable.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';

/// Season-wide totals for the manager's overview.
class OverallTotalsEntity extends Equatable {
  const OverallTotalsEntity({required this.members, required this.totalMeals, required this.mealRate, required this.totalCost, required this.depositNet, required this.messBalance, required this.fundBalance, required this.dueMembers});

  final int members;
  final double totalMeals;
  final double mealRate;
  final double totalCost;
  final double depositNet;

  /// Net deposits minus total cost.
  final double messBalance;
  final double fundBalance;

  /// Members whose remaining is negative.
  final int dueMembers;

  @override
  List<Object?> get props => [members, totalMeals, mealRate, totalCost, depositNet, messBalance, fundBalance, dueMembers];
}

/// One row of the manager's member list.
class MemberBalanceEntity extends Equatable {
  const MemberBalanceEntity({required this.member, required this.meals, required this.mealCost, required this.deposit, required this.remaining});

  final SummaryMemberEntity member;
  final double meals;
  final double mealCost;
  final double deposit;
  final double remaining;

  @override
  List<Object?> get props => [member, meals, mealCost, deposit, remaining];
}

/// The manager's season overview: season-wide totals, every member's balance
/// and the manager's own summary ([mine], since a manager is a member too).
class SeasonOverallEntity extends Equatable {
  const SeasonOverallEntity({required this.totals, required this.members, required this.mine});

  final OverallTotalsEntity totals;
  final List<MemberBalanceEntity> members;
  final SeasonSummaryEntity mine;

  @override
  List<Object?> get props => [totals, members, mine];
}
