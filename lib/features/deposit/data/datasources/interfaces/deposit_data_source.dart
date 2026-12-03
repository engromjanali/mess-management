import 'package:mess_pilot/features/deposit/data/models/deposit_model.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';

/// Contract for any source that can provide & mutate deposits.
abstract class DepositDataSource {
  Future<List<DepositMemberModel>> getMembers();

  Future<List<DepositModel>> getDeposits(DepositFilter filter);

  Future<List<DepositModel>> getMyDeposits();

  Future<DepositModel> addDeposit({required String memberId, required double amount, required DateTime date, String? note});

  Future<DepositModel> updateDeposit({required String id, required double amount, required DateTime date, String? note});

  Future<void> deleteDeposit(String id);
}
