import 'package:material_ui/material_ui.dart' show DateTimeRange;
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_mess_summary_entity.dart';
import 'package:mess_pilot/features/deposit/presentation/bloc/deposit_view_mode.dart';

part 'deposit_state.freezed.dart';

/// Deposit states. Runtime-only, so no JSON serialization.
@Freezed(toJson: false, fromJson: false)
class DepositState with _$DepositState {
  /// Before the first load.
  const factory DepositState.initial() = DepositInitial;

  /// The list is loading for the first time.
  const factory DepositState.loading() = DepositLoading;

  /// Deposits loaded (or just mutated).
  ///
  /// [mode] is the active filter; [selectedMember] / [selectedDate] describe
  /// what that filter currently points at. [members] backs the add/edit picker
  /// and the by-member filter (empty for non-admins). [saving] flags an
  /// in-flight add/update/delete so the UI can show subtle progress.
  /// [messSummary] is the admin-only, filter-independent mess overview.
  /// [memberOverview] is the server-side preview of the add form's selected
  /// member's deposits — never derived from the filtered list.
  const factory DepositState.loaded({
    required DepositViewMode mode,
    required List<DepositEntity> deposits,
    required List<DepositMemberEntity> members,
    required DepositDateFilter dateFilter,
    required DateTime selectedDate,
    required bool isAdmin,
    DepositMemberEntity? selectedMember,
    DateTimeRange? selectedRange,
    @Default(false) bool saving,
    @Default(false) bool isLoading,
    DepositMessSummaryEntity? messSummary,
    @Default([]) List<DepositEntity> memberOverview,
  }) = DepositLoaded;

  /// Loading failed.
  const factory DepositState.error(String message) = DepositError;
}
