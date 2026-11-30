import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/errors/failures.dart' hide Failure;
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/deposit/domain/repositories/deposit_repository.dart';
import 'package:mess_pilot/features/deposit/domain/usecases/deposit_usecases.dart';
import 'package:mess_pilot/features/deposit/presentation/bloc/deposit_bloc.dart';
import 'package:mess_pilot/features/deposit/presentation/bloc/deposit_event.dart';
import 'package:mess_pilot/features/deposit/presentation/bloc/deposit_state.dart';
import 'package:mess_pilot/features/deposit/presentation/widgets/deposit_formatters.dart';

DepositEntity _deposit(String id, String memberId) => DepositEntity(id: id, memberId: memberId, memberName: memberId, amount: 500, date: DateTime(2026, 12));

/// Each member's deposits arrive when the test completes that member's request.
class _FakeDepositRepository implements DepositRepository {
  Result<List<DepositMemberEntity>> members = Success(data: const [DepositMemberEntity(id: 'a', name: 'A'), DepositMemberEntity(id: 'b', name: 'B')]);
  final memberRequests = <String, Completer<Result<List<DepositEntity>>>>{};
  Result<void> deleteResult = Success(data: null);

  @override
  ResultFuture<List<DepositMemberEntity>> getMembers() async => members;

  @override
  ResultFuture<List<DepositEntity>> getAllDeposits() async => Success(data: [_deposit('1', 'a'), _deposit('2', 'b')]);

  @override
  ResultFuture<List<DepositEntity>> getMemberDeposits(String memberId) => (memberRequests[memberId] = Completer()).future;

  @override
  ResultFuture<List<DepositEntity>> getMyDeposits() async => Success(data: const []);

  @override
  ResultVoid deleteDeposit(String id) async => deleteResult;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  late _FakeDepositRepository repository;
  late DepositBloc bloc;

  setUp(() {
    repository = _FakeDepositRepository();
    bloc = DepositBloc(
      GetDepositMembersUseCase(repository),
      GetAllDepositsUseCase(repository),
      GetMemberDepositsUseCase(repository),
      GetDepositsByDateUseCase(repository),
      GetDepositsInRangeUseCase(repository),
      GetMyDepositsUseCase(repository),
      AddDepositUseCase(repository),
      UpdateDepositUseCase(repository),
      DeleteDepositUseCase(repository),
    );
  });

  tearDown(() => bloc.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<DepositLoaded> start() async {
    bloc.add(const DepositEvent.started(isAdmin: true));
    await settle();
    return bloc.state as DepositLoaded;
  }

  test("a slow answer for an earlier member doesn't replace the newer member's list", () async {
    await start();
    bloc.add(const DepositEvent.selectMember('a'));
    await settle();
    bloc.add(const DepositEvent.selectMember('b'));
    await settle();

    repository.memberRequests['b']!.complete(Success(data: [_deposit('2', 'b')]));
    await settle();
    repository.memberRequests['a']!.complete(Success(data: [_deposit('1', 'a')]));
    await settle();

    final state = bloc.state as DepositLoaded;
    expect(state.selectedMember?.id, 'b');
    expect(state.deposits.map((d) => d.memberId), ['b']);
  });

  test('a failed delete reports the error and keeps the list on screen', () async {
    final loaded = await start();
    repository.deleteResult = Failure(error: const ServerFailure(message: 'This mess has no active season.', statusCode: 400));
    final states = <DepositState>[];
    final sub = bloc.stream.listen(states.add);

    bloc.add(const DepositEvent.delete('1'));
    await settle();
    await sub.cancel();

    expect(states.whereType<DepositError>().single.message, 'This mess has no active season.');
    final last = bloc.state as DepositLoaded;
    expect((last.deposits, last.saving), (loaded.deposits, false));
  });

  test('a failed member load is reported instead of leaving an empty picker silently', () async {
    repository.members = Failure(error: const ServerFailure(message: 'You are not connected to an active mess.', statusCode: 400));
    final states = <DepositState>[];
    final sub = bloc.stream.listen(states.add);

    await start();
    await sub.cancel();

    expect(states.whereType<DepositError>().single.message, 'You are not connected to an active mess.');
    expect(bloc.state, isA<DepositLoaded>());
  });

  test('edit amounts have no thousands separator so the form can read them back', () {
    expect(DepositFormatters.plainAmount(1500), '1500');
    expect(DepositFormatters.plainAmount(-1250.5), '1250.5');
    expect(double.tryParse(DepositFormatters.plainAmount(123456.75)), 123456.75);
  });
}
