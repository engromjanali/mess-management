import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/errors/failures.dart' show ServerFailure;
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/domain/repositories/cost_repository.dart';
import 'package:mess_pilot/features/cost/domain/usecases/cost_usecases.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/deposit/domain/repositories/deposit_repository.dart';
import 'package:mess_pilot/features/deposit/domain/usecases/deposit_usecases.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_entity.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/domain/repositories/meal_admin_repository.dart';
import 'package:mess_pilot/features/meal/domain/repositories/meal_repository.dart';
import 'package:mess_pilot/features/meal/domain/usecases/get_meal_admin_data_usecase.dart';
import 'package:mess_pilot/features/meal/domain/usecases/get_meal_overview_usecase.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/repositories/season_summary_repository.dart';
import 'package:mess_pilot/features/season_summary/domain/usecases/get_member_season_summary_usecase.dart';
import 'package:mess_pilot/features/season_summary/domain/usecases/get_my_season_summary_usecase.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_event.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';

const _totals = SummaryTotalsEntity(meals: 6, mealDays: 2, mealRate: 10, mealCost: 60, depositCredit: 100, depositDebit: 0, depositNet: 100, shoppingTotal: 0, shoppingEntries: 0, remaining: 40);
const _summary = SeasonSummaryEntity(seasonName: 'July', seasonStart: null, seasonEnd: null, seasonStatus: 'running', messName: 'Green House', messAddress: '', member: null, totals: _totals);

class _SummaryRepository implements SeasonSummaryRepository {
  int calls = 0;
  String? memberRequested;
  bool fail = false;

  @override
  ResultFuture<SeasonSummaryEntity> getMemberSummary(String memberId) async {
    memberRequested = memberId;
    return const Result.success(data: _summary);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  ResultFuture<SeasonSummaryEntity> getMySummary() async {
    calls++;
    return fail ? Result.failure(error: ServerFailure(message: 'This mess has no active season.')) : const Result.success(data: _summary);
  }
}

class _MealRepository implements MealRepository {
  int calls = 0;

  @override
  ResultFuture<MealOverviewEntity> getMealOverview() async {
    calls++;
    return Result.success(data: MealOverviewEntity(userName: 'A', mealRate: 10, days: [MealEntity(date: DateTime(2026, 7), lunch: 6)]));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MealAdminRepository implements MealAdminRepository {
  MealAdminFilter? filter;

  @override
  ResultFuture<MealAdminEntity> getAdminData(MealAdminFilter filter) async {
    this.filter = filter;
    return Result.success(data: MealAdminEntity(members: const [], mealRate: 10, entries: [MemberMealEntity(memberId: '9', date: DateTime(2026, 7), lunch: 2), MemberMealEntity(memberId: '9', date: DateTime(2026, 7, 3), lunch: 1)]));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DepositRepository implements DepositRepository {
  DepositFilter? filter;

  @override
  ResultFuture<List<DepositEntity>> getDeposits(DepositFilter filter) async {
    this.filter = filter;
    return const Result.success(data: []);
  }

  @override
  ResultFuture<List<DepositEntity>> getMyDeposits() async => const Result.success(data: []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CostRepository implements CostRepository {
  @override
  ResultFuture<CostSeasonEntity> getCosts(CostFilter filter) async => const Result.success(data: CostSeasonEntity(seasonName: 'July', costs: [], summary: CostSummaryEntity(total: 0, entries: 0, items: 0)));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _SummaryRepository summaries;
  late _MealRepository meals;
  late _MealAdminRepository adminMeals;
  late _DepositRepository deposits;
  late SeasonSummaryBloc bloc;

  SeasonSummaryBloc buildBloc({String? memberId}) => SeasonSummaryBloc(
    GetMySeasonSummaryUseCase(summaries),
    GetMemberSeasonSummaryUseCase(summaries),
    GetMealOverviewUseCase(meals),
    GetMealAdminDataUseCase(adminMeals),
    GetMyDepositsUseCase(deposits),
    GetDepositsUseCase(deposits),
    GetCostsUseCase(_CostRepository()),
    memberId,
  );

  setUp(() {
    summaries = _SummaryRepository();
    meals = _MealRepository();
    adminMeals = _MealAdminRepository();
    deposits = _DepositRepository();
    bloc = buildBloc();
  });

  tearDown(() => bloc.close());

  test('loads only the totals first; records stay untouched until opened', () async {
    bloc.add(const SeasonSummaryLoaded());
    await bloc.stream.firstWhere((s) => s.status == SummaryLoadStatus.loaded);
    expect(bloc.state.summary, _summary);
    expect(meals.calls, 0);
    expect(bloc.state.meals.status, SummaryLoadStatus.idle);
  });

  test('opening a section loads it once; a repeat does not refetch', () async {
    bloc.add(const SeasonSummaryDetailRequested(SummarySection.meals));
    await bloc.stream.firstWhere((s) => s.meals.status == SummaryLoadStatus.loaded);
    bloc.add(const SeasonSummaryDetailRequested(SummarySection.meals));
    await Future<void>.delayed(Duration.zero);
    expect(meals.calls, 1);
    expect(bloc.state.meals.items, hasLength(1));
  });

  test('refresh reloads sections that were opened, not the others', () async {
    bloc.add(const SeasonSummaryDetailRequested(SummarySection.meals));
    await bloc.stream.firstWhere((s) => s.meals.status == SummaryLoadStatus.loaded);
    bloc.add(const SeasonSummaryLoaded());
    await bloc.stream.firstWhere((s) => s.summary != null && s.meals.status == SummaryLoadStatus.loaded);
    expect(meals.calls, 2);
    expect(bloc.state.deposits.status, SummaryLoadStatus.idle);
  });

  test('a failed first load keeps the backend message', () async {
    summaries.fail = true;
    bloc.add(const SeasonSummaryLoaded());
    await bloc.stream.firstWhere((s) => s.status == SummaryLoadStatus.failed);
    expect((bloc.state.error as ServerFailure).message, contains('no active season'));
  });

  test('a report request loads the totals and only the requested sections', () async {
    bloc.add(const SeasonSummaryReportRequested({SummarySection.meals, SummarySection.deposits}));
    await bloc.stream.firstWhere((s) => s.summary != null && s.meals.status == SummaryLoadStatus.loaded && s.deposits.status == SummaryLoadStatus.loaded);
    expect(meals.calls, 1);
    expect(bloc.state.costs.status, SummaryLoadStatus.idle, reason: 'shopping was not requested');
  });

  test('a manager viewing a member loads that member through the admin endpoints', () async {
    final memberBloc = buildBloc(memberId: '9');
    addTearDown(memberBloc.close);
    memberBloc.add(const SeasonSummaryLoaded());
    await memberBloc.stream.firstWhere((s) => s.status == SummaryLoadStatus.loaded);
    expect(summaries.memberRequested, '9');
    expect(summaries.calls, 0, reason: 'the signed-in user\'s own summary must not be loaded');

    memberBloc.add(const SeasonSummaryDetailRequested(SummarySection.meals));
    memberBloc.add(const SeasonSummaryDetailRequested(SummarySection.deposits));
    await memberBloc.stream.firstWhere((s) => s.meals.status == SummaryLoadStatus.loaded && s.deposits.status == SummaryLoadStatus.loaded);
    expect(adminMeals.filter?.memberId, '9');
    expect(deposits.filter?.memberId, '9');
    expect(memberBloc.state.meals.items.first.date, DateTime(2026, 7, 3), reason: 'newest day first');
    expect(meals.calls, 0);
  });
}
