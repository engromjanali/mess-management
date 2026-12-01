import 'package:material_ui/material_ui.dart' show DateTimeRange;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/fund/domain/entities/fund_entity.dart';
import 'package:mess_pilot/features/fund/domain/usecases/fund_usecases.dart';
import 'package:mess_pilot/features/fund/presentation/bloc/fund_date_filter.dart';
import 'package:mess_pilot/features/fund/presentation/bloc/fund_event.dart';
import 'package:mess_pilot/features/fund/presentation/bloc/fund_state.dart';

/// Fund BLoC — loads fund entries under the active date scope (all time, a
/// single day, or a custom range) and applies add / update / delete mutations.
@injectable
class FundBloc extends Bloc<FundEvent, FundState> {
  final GetAllFundsUseCase _getAllFunds;
  final GetFundsByDateUseCase _getFundsByDate;
  final GetFundsInRangeUseCase _getFundsInRange;
  final AddFundUseCase _addFund;
  final UpdateFundUseCase _updateFund;
  final DeleteFundUseCase _deleteFund;

  // ── Current filter state ──────────────────────────────────────────────
  bool _isAdmin = false;
  FundDateFilter _dateFilter = FundDateFilter.allTime;
  DateTime _selectedDate = DateTime.now();
  DateTimeRange? _selectedRange;
  // Bumped by every reload; a response whose number is no longer current is dropped,
  // so a slow earlier filter can't overwrite the list of a newer one.
  int _reloadRequest = 0;

  FundBloc(this._getAllFunds, this._getFundsByDate, this._getFundsInRange, this._addFund, this._updateFund, this._deleteFund) : super(const FundState.initial()) {
    on<FundStarted>(_onStarted);
    on<FundChangeDateFilter>(_onChangeDateFilter);
    on<FundSelectDate>(_onSelectDate);
    on<FundSelectRange>(_onSelectRange);
    on<FundAdd>(_onAdd);
    on<FundUpdate>(_onUpdate);
    on<FundDelete>(_onDelete);
  }

  Future<void> _onStarted(FundStarted event, Emitter<FundState> emit) async {
    _isAdmin = event.isAdmin;
    emit(const FundState.loading());
    await _reload(emit);
  }

  Future<void> _onChangeDateFilter(FundChangeDateFilter event, Emitter<FundState> emit) async {
    _dateFilter = event.filter;
    _emitLoading(emit);
    await _reload(emit);
  }

  Future<void> _onSelectDate(FundSelectDate event, Emitter<FundState> emit) async {
    _dateFilter = FundDateFilter.day;
    _selectedDate = DateTime(event.date.year, event.date.month, event.date.day);
    _emitLoading(emit);
    await _reload(emit);
  }

  Future<void> _onSelectRange(FundSelectRange event, Emitter<FundState> emit) async {
    _dateFilter = FundDateFilter.range;
    _selectedRange = DateTimeRange(start: event.start, end: event.end);
    _emitLoading(emit);
    await _reload(emit);
  }

  Future<void> _onAdd(FundAdd event, Emitter<FundState> emit) async {
    _emitSaving(emit);
    final result = await _addFund(AddFundParams(amount: event.amount, date: event.date, note: event.note));
    await _afterMutation(emit, result);
  }

  Future<void> _onUpdate(FundUpdate event, Emitter<FundState> emit) async {
    _emitSaving(emit);
    final result = await _updateFund(UpdateFundParams(id: event.id, amount: event.amount, date: event.date, note: event.note));
    await _afterMutation(emit, result);
  }

  Future<void> _onDelete(FundDelete event, Emitter<FundState> emit) async {
    _emitSaving(emit);
    final result = await _deleteFund(event.id);
    await _afterMutation(emit, result);
  }

  /// Loads funds for the current date scope and emits a loaded state.
  Future<void> _reload(Emitter<FundState> emit) async {
    final request = ++_reloadRequest;
    final Result<List<FundEntity>> result;
    switch (_dateFilter) {
      case FundDateFilter.allTime:
        result = await _getAllFunds(const NoParams());
      case FundDateFilter.day:
        result = await _getFundsByDate(_selectedDate);
      case FundDateFilter.range:
        final range = _selectedRange;
        result = range == null ? await _getAllFunds(const NoParams()) : await _getFundsInRange(FundRangeParams(start: range.start, end: range.end));
    }
    if (request != _reloadRequest) return; // A newer filter or mutation took over.

    result.when(success: (s) => emit(_loaded(s.data)), failure: (f) => _emitErrorKeepingContent(emit, f.error.toString()));
  }

  /// Keeps the current list on screen while a scope reload is in flight,
  /// instead of blanking the whole UI with a full loader. Only the initial
  /// load falls back to [FundState.loading].
  void _emitLoading(Emitter<FundState> emit) {
    final current = state;
    if (current is FundLoaded) emit(current.copyWith(isLoading: true));
  }

  /// Emits [message] for the screen's snack bar, then puts the loaded content
  /// back so a failed scope reload doesn't blank the page.
  void _emitErrorKeepingContent(Emitter<FundState> emit, String message) {
    final current = state;
    emit(FundState.error(message));
    if (current is FundLoaded) emit(current.copyWith(saving: false, isLoading: false));
  }

  /// Keeps current data visible while a mutation is in flight.
  void _emitSaving(Emitter<FundState> emit) {
    final current = state;
    if (current is FundLoaded) {
      emit(current.copyWith(saving: true));
    }
  }

  /// On a failed mutation surface the error (the screen shows it as a snack
  /// bar) and keep the current list visible; otherwise reload the active list.
  Future<void> _afterMutation(Emitter<FundState> emit, Result<dynamic> result) async {
    if (result.isFailure) {
      final current = state;
      emit(FundState.error(result.error.toString()));
      if (current is FundLoaded) emit(current.copyWith(saving: false));
      return;
    }
    await _reload(emit);
  }

  FundState _loaded(List<FundEntity> funds) => FundState.loaded(funds: funds, dateFilter: _dateFilter, selectedDate: _selectedDate, isAdmin: _isAdmin, selectedRange: _selectedRange);
}
