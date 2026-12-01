import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/domain/usecases/cost_usecases.dart';
import 'package:mess_pilot/features/cost/presentation/bloc/cost_event.dart';
import 'package:mess_pilot/features/cost/presentation/bloc/cost_state.dart';

/// Cost (Cost) BLoC — loads the entry list and applies add / update / delete
/// mutations, reloading the list afterwards.
@injectable
class CostBloc extends Bloc<CostEvent, CostState> {
  final GetCostMembersUseCase _getMembers;
  final GetCostsUseCase _getCosts;
  final AddCostUseCase _addCost;
  final UpdateCostUseCase _updateCost;
  final DeleteCostUseCase _deleteCost;

  bool _isAdmin = false;
  List<CostMemberEntity> _members = const [];
  CostFilter _filter = CostFilter.empty;

  // Bumped by every reload; a response whose number is no longer current is dropped,
  // so a slow earlier filter can't overwrite the list of a newer one.
  int _reloadRequest = 0;

  CostBloc(this._getMembers, this._getCosts, this._addCost, this._updateCost, this._deleteCost) : super(const CostState.initial()) {
    on<CostStarted>(_onStarted);
    on<CostRefresh>(_onRefresh);
    on<CostFilterChanged>(_onFilterChanged);
    on<CostAdd>(_onAdd);
    on<CostUpdate>(_onUpdate);
    on<CostDelete>(_onDelete);
  }

  Future<void> _onStarted(CostStarted event, Emitter<CostState> emit) async {
    _isAdmin = event.isAdmin;
    emit(const CostState.loading());

    if (_isAdmin) {
      final membersResult = await _getMembers(const NoParams());
      // Show why the member picker is empty instead of hiding the failure.
      membersResult.when(
        success: (s) => _members = s.data,
        failure: (f) {
          _members = const [];
          emit(CostState.error(f.error.toString()));
        },
      );
    } else {
      _members = const [];
    }

    await _reload(emit);
  }

  Future<void> _onRefresh(CostRefresh event, Emitter<CostState> emit) async {
    _emitLoading(emit);
    await _reload(emit);
  }

  Future<void> _onFilterChanged(CostFilterChanged event, Emitter<CostState> emit) async {
    if (event.filter == _filter) return;
    _filter = event.filter;
    _emitLoading(emit);
    await _reload(emit);
  }

  Future<void> _onAdd(CostAdd event, Emitter<CostState> emit) async {
    _emitSaving(emit);
    final result = await _addCost(AddCostParams(personId: event.personId, date: event.date, items: event.items));
    await _afterMutation(emit, result, flagSaved: true);
  }

  Future<void> _onUpdate(CostUpdate event, Emitter<CostState> emit) async {
    _emitSaving(emit);
    final result = await _updateCost(UpdateCostParams(id: event.id, personId: event.personId, date: event.date, items: event.items));
    await _afterMutation(emit, result, flagSaved: true);
  }

  Future<void> _onDelete(CostDelete event, Emitter<CostState> emit) async {
    _emitSaving(emit);
    final result = await _deleteCost(event.id);
    await _afterMutation(emit, result);
  }

  /// Loads the entry list and emits a loaded state. A stale response (a newer
  /// filter or mutation already reloaded) is dropped.
  Future<void> _reload(Emitter<CostState> emit, {bool justSaved = false}) async {
    final request = ++_reloadRequest;
    final result = await _getCosts(_filter);
    if (request != _reloadRequest) return; // A newer filter or mutation took over.
    result.when(
      success: (s) => emit(_loaded(s.data, justSaved: justSaved)),
      failure: (f) => _emitErrorKeepingContent(emit, f.error.toString()),
    );
  }

  /// Keeps the current list on screen while a filter / refresh reload is in
  /// flight, instead of blanking the whole UI with a full loader. Only the
  /// initial load falls back to [CostState.loading].
  void _emitLoading(Emitter<CostState> emit) {
    final current = state;
    if (current is CostLoaded) emit(current.copyWith(isLoading: true, justSaved: false));
  }

  /// Emits [message] for the screen's snack bar, then puts the loaded content
  /// back so a failed filter reload doesn't blank the page.
  void _emitErrorKeepingContent(Emitter<CostState> emit, String message) {
    final current = state;
    emit(CostState.error(message));
    if (current is CostLoaded) emit(current.copyWith(saving: false, isLoading: false, justSaved: false));
  }

  /// Keeps current data visible while a mutation is in flight.
  void _emitSaving(Emitter<CostState> emit) {
    final current = state;
    if (current is CostLoaded) {
      emit(current.copyWith(saving: true, justSaved: false));
    }
  }

  /// On a failed mutation surface the error (the screen shows it as a snack
  /// bar) and keep the current list visible; otherwise reload the list.
  Future<void> _afterMutation(Emitter<CostState> emit, Result<dynamic> result, {bool flagSaved = false}) async {
    if (result.isFailure) {
      final current = state;
      emit(CostState.error(result.error.toString()));
      if (current is CostLoaded) emit(current.copyWith(saving: false));
      return;
    }
    await _reload(emit, justSaved: flagSaved);
  }

  CostState _loaded(CostSeasonEntity season, {bool justSaved = false}) {
    // Members can't list the roster, so it's read off the unfiltered list once
    // and kept: a filtered list would shrink the member picker.
    if (!_isAdmin && _filter == CostFilter.empty) _members = _rosterOf(season.costs);
    return CostState.loaded(costs: season.costs, summary: season.summary, seasonName: season.seasonName, members: _members, isAdmin: _isAdmin, justSaved: justSaved);
  }

  List<CostMemberEntity> _rosterOf(List<CostEntity> costs) {
    final roster = <String, CostMemberEntity>{};
    for (final cost in costs) {
      roster.putIfAbsent(cost.personId, () => CostMemberEntity(id: cost.personId, name: cost.personName, photoUrl: cost.personPhotoUrl));
    }
    return roster.values.toList();
  }
}
