import 'package:equatable/equatable.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';

/// The record lists a summary can expand.
enum SummarySection { meals, deposits, costs }

enum SummaryLoadStatus { idle, loading, loaded, failed }

/// One lazily loaded record list. Nothing is fetched while [status] is idle.
class SummaryDetail<T> extends Equatable {
  const SummaryDetail({this.status = SummaryLoadStatus.idle, this.items = const [], this.error});

  final SummaryLoadStatus status;
  final List<T> items;
  final Object? error;

  @override
  List<Object?> get props => [status, items, error];
}

/// Season summary state: the totals, then the records of every opened section.
class SeasonSummaryState extends Equatable {
  const SeasonSummaryState({
    this.status = SummaryLoadStatus.idle,
    this.summary,
    this.error,
    this.meals = const SummaryDetail(),
    this.deposits = const SummaryDetail(),
    this.costs = const SummaryDetail(),
  });

  final SummaryLoadStatus status;
  final SeasonSummaryEntity? summary;
  final Object? error;
  final SummaryDetail<MealEntity> meals;
  final SummaryDetail<DepositEntity> deposits;
  final SummaryDetail<CostEntity> costs;

  SeasonSummaryState copyWith({
    SummaryLoadStatus? status,
    SeasonSummaryEntity? summary,
    Object? error,
    SummaryDetail<MealEntity>? meals,
    SummaryDetail<DepositEntity>? deposits,
    SummaryDetail<CostEntity>? costs,
  }) => SeasonSummaryState(
    status: status ?? this.status,
    summary: summary ?? this.summary,
    error: error,
    meals: meals ?? this.meals,
    deposits: deposits ?? this.deposits,
    costs: costs ?? this.costs,
  );

  @override
  List<Object?> get props => [status, summary, error, meals, deposits, costs];
}
