import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';

part 'cost_event.freezed.dart';

/// Cost (Cost) events. Runtime-only, so no JSON serialization.
@Freezed(toJson: false, fromJson: false)
class CostEvent with _$CostEvent {
  /// Initial load. [isAdmin] gates add / edit / delete and the entry tab.
  const factory CostEvent.started({required bool isAdmin}) = CostStarted;

  /// Reload the list.
  const factory CostEvent.refresh() = CostRefresh;

  /// Load the entries matching a new filter (the server does the filtering).
  const factory CostEvent.filterChanged(CostFilter filter) = CostFilterChanged;

  /// Record a Cost entry for one member.
  const factory CostEvent.add({required String personId, required DateTime date, required List<CostItemEntity> items}) = CostAdd;

  /// Edit an existing Cost entry.
  const factory CostEvent.update({required String id, required String personId, required DateTime date, required List<CostItemEntity> items}) = CostUpdate;

  /// Remove a Cost entry.
  const factory CostEvent.delete(String id) = CostDelete;
}
