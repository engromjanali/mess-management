import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';

part 'cost_state.freezed.dart';

/// Cost (Cost) states. Runtime-only, so no JSON serialization.
@Freezed(toJson: false, fromJson: false)
class CostState with _$CostState {
  /// Before the first load.
  const factory CostState.initial() = CostInitial;

  /// The list is loading for the first time.
  const factory CostState.loading() = CostLoading;

  /// Entries of the active season [seasonName] matching the current filter
  /// loaded (or just mutated), with their server-side [summary]. [members] backs the entry person
  /// picker (empty for non-admins). [isAdmin] gates add / edit / delete.
  /// [saving] flags an in-flight mutation; [justSaved] briefly flags a
  /// successful add / update so the UI can react (e.g. jump to the list).
  /// [isLoading] flags an in-flight filter / refresh reload so the UI can
  /// show subtle progress while the current list stays visible.
  const factory CostState.loaded({
    required List<CostEntity> costs,
    required CostSummaryEntity summary,
    required String seasonName,
    required List<CostMemberEntity> members,
    required bool isAdmin,
    @Default(false) bool saving,
    @Default(false) bool justSaved,
    @Default(false) bool isLoading,
  }) = CostLoaded;

  /// Loading failed.
  const factory CostState.error(String message) = CostError;
}
