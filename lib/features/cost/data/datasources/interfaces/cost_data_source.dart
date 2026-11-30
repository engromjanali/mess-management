import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/data/models/cost_model.dart';

/// Contract for any source that can provide & mutate Cost/cost entries.
abstract class CostDataSource {
  Future<List<CostMemberModel>> getMembers();

  /// The active season's cost entries matching [filter] (filtered by the server).
  Future<CostSeasonModel> getCosts(CostFilter filter);

  Future<CostModel> addCost({required String personId, required DateTime date, required List<CostItemEntity> items});

  Future<CostModel> updateCost({required String id, required String personId, required DateTime date, required List<CostItemEntity> items});

  Future<void> deleteCost(String id);
}
