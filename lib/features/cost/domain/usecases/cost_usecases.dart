import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/domain/repositories/cost_repository.dart';

/// Loads the member roster (for the entry person picker).
@lazySingleton
class GetCostMembersUseCase implements UseCase<List<CostMemberEntity>, NoParams> {
  final CostRepository _repository;
  GetCostMembersUseCase(this._repository);

  @override
  ResultFuture<List<CostMemberEntity>> call(NoParams params) => _repository.getMembers();
}

/// Loads the active season and the cost entries matching a [CostFilter].
@lazySingleton
class GetCostsUseCase implements UseCase<CostSeasonEntity, CostFilter> {
  final CostRepository _repository;
  GetCostsUseCase(this._repository);

  @override
  ResultFuture<CostSeasonEntity> call(CostFilter params) => _repository.getCosts(params);
}

/// Params for recording a Cost/cost entry.
class AddCostParams extends Equatable {
  final String personId;
  final DateTime date;
  final List<CostItemEntity> items;

  const AddCostParams({required this.personId, required this.date, required this.items});

  @override
  List<Object?> get props => [personId, date, items];
}

/// Records a Cost/cost entry.
@lazySingleton
class AddCostUseCase implements UseCase<CostEntity, AddCostParams> {
  final CostRepository _repository;
  AddCostUseCase(this._repository);

  @override
  ResultFuture<CostEntity> call(AddCostParams params) => _repository.addCost(personId: params.personId, date: params.date, items: params.items);
}

/// Params for editing an existing Cost/cost entry.
class UpdateCostParams extends Equatable {
  final String id;
  final String personId;
  final DateTime date;
  final List<CostItemEntity> items;

  const UpdateCostParams({required this.id, required this.personId, required this.date, required this.items});

  @override
  List<Object?> get props => [id, personId, date, items];
}

/// Edits an existing Cost/cost entry.
@lazySingleton
class UpdateCostUseCase implements UseCase<CostEntity, UpdateCostParams> {
  final CostRepository _repository;
  UpdateCostUseCase(this._repository);

  @override
  ResultFuture<CostEntity> call(UpdateCostParams params) => _repository.updateCost(id: params.id, personId: params.personId, date: params.date, items: params.items);
}

/// Removes a Cost/cost entry by id.
@lazySingleton
class DeleteCostUseCase implements UseCase<void, String> {
  final CostRepository _repository;
  DeleteCostUseCase(this._repository);

  @override
  ResultVoid call(String id) => _repository.deleteCost(id);
}
