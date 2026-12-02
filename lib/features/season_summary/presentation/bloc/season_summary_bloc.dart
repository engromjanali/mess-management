import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/domain/usecases/cost_usecases.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/deposit/domain/usecases/deposit_usecases.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_entity.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/domain/usecases/get_meal_admin_data_usecase.dart';
import 'package:mess_pilot/features/meal/domain/usecases/get_meal_overview_usecase.dart';
import 'package:mess_pilot/features/season_summary/domain/usecases/get_member_season_summary_usecase.dart';
import 'package:mess_pilot/features/season_summary/domain/usecases/get_my_season_summary_usecase.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_event.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';

/// Season summary BLoC. Loads the totals and each section's records separately:
/// records are fetched when a section asks for them, and reloaded on refresh.
///
/// A null [memberId] is the signed-in user's own summary. A manager passes a
/// membership id to see that member's summary and records instead.
@injectable
class SeasonSummaryBloc extends Bloc<SeasonSummaryEvent, SeasonSummaryState> {
  SeasonSummaryBloc(this._getSummary, this._getMemberSummary, this._getMeals, this._getMemberMeals, this._getDeposits, this._getMemberDeposits, this._getCosts, @factoryParam this.memberId) : super(const SeasonSummaryState()) {
    on<SeasonSummaryLoaded>(_onLoaded);
    on<SeasonSummaryDetailRequested>(_onDetailRequested);
    on<SeasonSummaryReportRequested>(_onReportRequested);
  }

  final String? memberId;

  final GetMySeasonSummaryUseCase _getSummary;
  final GetMemberSeasonSummaryUseCase _getMemberSummary;
  final GetMealOverviewUseCase _getMeals;
  final GetMealAdminDataUseCase _getMemberMeals;
  final GetMyDepositsUseCase _getDeposits;
  final GetDepositsUseCase _getMemberDeposits;
  final GetCostsUseCase _getCosts;

  Future<void> _onLoaded(SeasonSummaryLoaded event, Emitter<SeasonSummaryState> emit) async {
    try {
      if (state.summary == null) emit(state.copyWith(status: SummaryLoadStatus.loading));
      final id = memberId;
      final result = id == null ? await _getSummary(const NoParams()) : await _getMemberSummary(id);
      switch (result) {
        case Success(:final data):
          emit(state.copyWith(status: SummaryLoadStatus.loaded, summary: data));
          // Records already opened would otherwise show stale rows next to fresh totals.
          for (final section in SummarySection.values) {
            if (_detailStatus(section) != SummaryLoadStatus.idle) await _loadDetail(section, emit);
          }
        case Failure(:final error):
          emit(state.copyWith(status: state.summary == null ? SummaryLoadStatus.failed : SummaryLoadStatus.loaded, error: error));
      }
    } finally {
      event.done?.complete();
    }
  }

  Future<void> _onDetailRequested(SeasonSummaryDetailRequested event, Emitter<SeasonSummaryState> emit) async {
    final status = _detailStatus(event.section);
    if (status == SummaryLoadStatus.loading || status == SummaryLoadStatus.loaded) return;
    await _loadDetail(event.section, emit);
  }

  Future<void> _onReportRequested(SeasonSummaryReportRequested event, Emitter<SeasonSummaryState> emit) async {
    await _onLoaded(const SeasonSummaryLoaded(), emit);
    if (state.summary == null) return;
    // In section order, one after another: the report waits for all of them.
    for (final section in SummarySection.values.where(event.sections.contains)) {
      await _loadDetail(section, emit);
    }
  }

  SummaryLoadStatus _detailStatus(SummarySection section) => switch (section) {
    SummarySection.meals => state.meals.status,
    SummarySection.deposits => state.deposits.status,
    SummarySection.costs => state.costs.status,
  };

  Future<void> _loadDetail(SummarySection section, Emitter<SeasonSummaryState> emit) async {
    const loading = SummaryLoadStatus.loading;
    emit(switch (section) {
      SummarySection.meals => state.copyWith(meals: SummaryDetail(status: loading, items: state.meals.items)),
      SummarySection.deposits => state.copyWith(deposits: SummaryDetail(status: loading, items: state.deposits.items)),
      SummarySection.costs => state.copyWith(costs: SummaryDetail(status: loading, items: state.costs.items)),
    });
    switch (section) {
      case SummarySection.meals:
        final result = await _loadMeals();
        emit(state.copyWith(meals: result.when(success: (s) => SummaryDetail(status: SummaryLoadStatus.loaded, items: s.data), failure: (f) => SummaryDetail(status: SummaryLoadStatus.failed, error: f.error))));
      case SummarySection.deposits:
        final result = await _loadDeposits();
        emit(state.copyWith(deposits: result.when(success: (s) => SummaryDetail(status: SummaryLoadStatus.loaded, items: s.data), failure: (f) => SummaryDetail(status: SummaryLoadStatus.failed, error: f.error))));
      case SummarySection.costs:
        final result = await _getCosts(CostFilter(memberId: memberId, mine: memberId == null));
        emit(state.copyWith(costs: result.when(success: (s) => SummaryDetail(status: SummaryLoadStatus.loaded, items: s.data.costs), failure: (f) => SummaryDetail(status: SummaryLoadStatus.failed, error: f.error))));
    }
  }

  /// The member's meal days, newest first.
  ResultFuture<List<MealEntity>> _loadMeals() async {
    final id = memberId;
    if (id == null) {
      return switch (await _getMeals(const NoParams())) {
        Success(:final data) => Result.success(data: data.recentFirst),
        Failure(:final error) => Result.failure(error: error),
      };
    }
    return switch (await _getMemberMeals(MealAdminFilter(memberId: id))) {
      Success(:final data) => Result.success(data: [for (final entry in data.entries) MealEntity(date: entry.date, breakfast: entry.breakfast, lunch: entry.lunch, dinner: entry.dinner)]..sort((a, b) => b.date.compareTo(a.date))),
      Failure(:final error) => Result.failure(error: error),
    };
  }

  ResultFuture<List<DepositEntity>> _loadDeposits() {
    final id = memberId;
    return id == null ? _getDeposits(const NoParams()) : _getMemberDeposits(DepositFilter(memberId: id));
  }
}
