import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mess_pilot/features/deposit/presentation/bloc/deposit_view_mode.dart';

part 'deposit_event.freezed.dart';

/// Deposit events. Runtime-only, so no JSON serialization.
@Freezed(toJson: false, fromJson: false)
class DepositEvent with _$DepositEvent {
  /// Initial load. [isAdmin] decides whether admin filters are available;
  /// non-admins are locked to their own deposits.
  const factory DepositEvent.started({required bool isAdmin}) = DepositStarted;

  /// Switch the active filter mode (admin only).
  const factory DepositEvent.changeMode(DepositViewMode mode) = DepositChangeMode;

  /// Show deposits for [memberId] (switches to by-member mode). A null
  /// [memberId] means "all members".
  const factory DepositEvent.selectMember(String? memberId) = DepositSelectMember;

  /// Switch the date scope applied on the member view (e.g. to "all time").
  const factory DepositEvent.changeDateFilter(DepositDateFilter filter) = DepositChangeDateFilter;

  /// Narrow the member view to a single [date].
  const factory DepositEvent.selectDate(DateTime date) = DepositSelectDate;

  /// Narrow the member view to an inclusive date range.
  const factory DepositEvent.selectRange({required DateTime start, required DateTime end}) = DepositSelectRange;

  /// Load the selected member's own deposits for the add form's preview
  /// straight from the server (a null [memberId] clears the preview).
  const factory DepositEvent.loadMemberOverview(String? memberId) = DepositLoadMemberOverview;

  /// Record a deposit for one member. [amount] is signed
  /// (positive → credit, negative → debit).
  const factory DepositEvent.add({required String memberId, required double amount, required DateTime date, String? note}) = DepositAdd;

  /// Edit an existing deposit.
  const factory DepositEvent.update({required String id, required double amount, required DateTime date, String? note}) = DepositUpdate;

  /// Remove a deposit.
  const factory DepositEvent.delete(String id) = DepositDelete;
}
