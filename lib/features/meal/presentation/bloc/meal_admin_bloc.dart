import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/domain/usecases/add_meals_for_day_usecase.dart';
import 'package:mess_pilot/features/meal/domain/usecases/apply_meal_requests_usecase.dart';
import 'package:mess_pilot/features/meal/domain/usecases/delete_member_meal_usecase.dart';
import 'package:mess_pilot/features/meal/domain/usecases/get_meal_admin_data_usecase.dart';
import 'package:mess_pilot/features/meal/domain/usecases/update_member_meal_usecase.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_admin_event.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_admin_state.dart';

/// Admin meal-management BLoC — loads the roster and records and lets a manager
/// add a day's meals, and edit or delete a member's meal on a date.
///
/// The active member/date filters are held here so they survive reloads after
/// a save or delete; the loaded state always carries the latest of both, plus
/// `busy` while a refresh or change is in flight.
@injectable
class MealAdminBloc extends Bloc<MealAdminEvent, MealAdminState> {
  final GetMealAdminDataUseCase _getAdminData;
  final AddMealsForDayUseCase _addMealsForDay;
  final ApplyMealRequestsUseCase _applyMealRequests;
  final UpdateMemberMealUseCase _updateMemberMeal;
  final DeleteMemberMealUseCase _deleteMemberMeal;

  MealAdminEntity? _data;
  MealAdminFilter _filter = MealAdminFilter.empty;
  bool _busy = false;

  MealAdminBloc(this._getAdminData, this._addMealsForDay, this._applyMealRequests, this._updateMemberMeal, this._deleteMemberMeal) : super(const MealAdminState.initial()) {
    on<MealAdminEvent>(_onEvent);
  }

  Future<void> _onEvent(MealAdminEvent event, Emitter<MealAdminState> emit) async {
    await event.when(
      load: (date) {
        _filter = MealAdminFilter(date: date);
        return _load(emit);
      },
      // Without data yet there's nothing to keep on screen, so load in full.
      refresh: () => _data == null ? _load(emit) : _run(emit, _getAdminData.call),
      // The server filters, so a new selection loads the matching records.
      selectMember: (memberId) => _select(emit, MealAdminFilter(memberId: memberId, date: _filter.date)),
      selectDate: (date) => _select(emit, MealAdminFilter(memberId: _filter.memberId, date: date)),
      // Focus the list on the day just added so the result is visible.
      addForDay: (date, meals) => _run(
        emit,
        (filter) => _addMealsForDay(AddMealsForDayParams(date: date, meals: meals, filter: filter)),
        focusDate: date,
      ),
      applyRequests: (date, requestIds, meals) => _run(
        emit,
        (filter) => _applyMealRequests(ApplyMealRequestsParams(date: date, requestIds: requestIds, meals: meals, filter: filter)),
        focusDate: date,
      ),
      update: (memberId, date, breakfast, lunch, dinner) =>
          _run(emit, (filter) => _updateMemberMeal(UpdateMemberMealParams(memberId: memberId, date: date, breakfast: breakfast, lunch: lunch, dinner: dinner, filter: filter))),
      delete: (memberId, date) => _run(emit, (filter) => _deleteMemberMeal(DeleteMemberMealParams(memberId: memberId, date: date, filter: filter))),
    );
  }

  Future<void> _load(Emitter<MealAdminState> emit) async {
    emit(const MealAdminState.loading());

    final result = await _getAdminData(_filter);

    result.when(
      success: (success) {
        _data = success.data;
        _emitLoaded(emit);
      },
      failure: (failure) => emit(MealAdminState.error(failure.error.toString())),
    );
  }

  /// Switches to [filter] and loads the matching records, keeping the current
  /// list on screen as `busy` meanwhile. A failed load keeps the old filter.
  Future<void> _select(Emitter<MealAdminState> emit, MealAdminFilter filter) {
    if (filter == _filter) return Future.value();
    return _run(emit, (_) => _getAdminData(filter), filter: filter);
  }

  /// Runs a refresh or add/edit/delete while keeping the list on screen as
  /// `busy`, so the UI shows progress and blocks repeat taps. A second action
  /// that arrives while one is running is ignored. [action] receives the
  /// filter the returned records must match: the one the screen shows, or
  /// [focusDate]'s day after adding meals (to show the result).
  Future<void> _run(Emitter<MealAdminState> emit, ResultFuture<MealAdminEntity> Function(MealAdminFilter filter) action, {DateTime? focusDate, MealAdminFilter? filter}) async {
    if (_busy) return;
    _busy = true;
    _emitLoaded(emit);

    final next = filter ?? (focusDate == null ? _filter : MealAdminFilter(memberId: _filter.memberId, date: DateTime(focusDate.year, focusDate.month, focusDate.day)));
    final result = await action(next);
    _busy = false;

    result.when(
      success: (success) {
        _data = success.data;
        _filter = next;
        _emitLoaded(emit);
      },
      failure: (failure) => _emitActionError(emit, failure.error.toString()),
    );
  }

  /// Reports a failed action, then restores the loaded data so the screen
  /// keeps its list; listeners show [message] as a snack bar.
  void _emitActionError(Emitter<MealAdminState> emit, String message) {
    emit(MealAdminState.error(message));
    _emitLoaded(emit);
  }

  /// Re-emits the loaded state from the cached data, filters and busy flag.
  void _emitLoaded(Emitter<MealAdminState> emit) {
    final data = _data;
    if (data == null) return;
    emit(MealAdminState.loaded(data: data, selectedMemberId: _filter.memberId, selectedDate: _filter.date, busy: _busy));
  }
}
