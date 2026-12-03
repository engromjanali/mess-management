import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';

/// Deposit repository contract (abstraction in the domain layer).
abstract class DepositRepository {
  /// The roster of members a deposit can be recorded for.
  ResultFuture<List<DepositMemberEntity>> getMembers();

  /// The deposits of the active season matching [filter] (newest first).
  /// An empty filter returns every deposit.
  ResultFuture<List<DepositEntity>> getDeposits(DepositFilter filter);

  /// The signed-in user's own deposits only (newest first).
  ResultFuture<List<DepositEntity>> getMyDeposits();

  /// Records a deposit for **one** member at a time.
  ///
  /// [amount] keeps its sign — positive for a credit, negative for a debit.
  ResultFuture<DepositEntity> addDeposit({required String memberId, required double amount, required DateTime date, String? note});

  /// Edits an existing deposit.
  ResultFuture<DepositEntity> updateDeposit({required String id, required double amount, required DateTime date, String? note});

  /// Removes a deposit.
  ResultVoid deleteDeposit(String id);
}
