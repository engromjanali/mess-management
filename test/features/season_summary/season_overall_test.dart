import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/features/season_summary/data/models/season_overall_model.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_overall_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/repositories/season_summary_repository.dart';
import 'package:mess_pilot/features/season_summary/domain/usecases/get_season_overall_usecase.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_overall_bloc.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';

/// The shape `GET /api/v1/admin/season-summary` returns (see mm_backend `summary_views.py`).
const _json = <String, dynamic>{
  'season': {'id': 1, 'name': 'July 2026', 'start_date': '2026-07-01', 'end_date': null, 'status': 'running'},
  'mess': {'id': 1, 'name': 'Green House', 'address': 'Mirpur 10', 'email': '', 'phone': '', 'image': null},
  'totals': {
    'members': 3,
    'total_meals': 10.0,
    'meal_rate': 10.0,
    'total_cost': 100.0,
    'deposits': {'credit': 100.0, 'debit': 0.0, 'net': 100.0, 'entries': 1},
    'mess_balance': 0.0,
    'fund_balance': 250.0,
    'due_members': 1,
  },
  'members': [
    {'member_id': 5, 'name': 'Alice', 'photo': null, 'role': 'member', 'joined_at': '2026-07-01T08:00:00Z', 'active': true, 'meals': 6.0, 'meal_cost': 60.0, 'deposit': 100.0, 'remaining': 40.0},
    {'member_id': 6, 'name': 'Bob', 'photo': null, 'role': 'acting_manager', 'joined_at': '2026-07-01T08:00:00Z', 'active': true, 'meals': 4.0, 'meal_cost': 40.0, 'deposit': 0.0, 'remaining': -40.0},
  ],
  'mine': {
    'season': {'id': 1, 'name': 'July 2026', 'start_date': '2026-07-01', 'end_date': null, 'status': 'running'},
    'mess': {'id': 1, 'name': 'Green House', 'address': 'Mirpur 10', 'email': '', 'phone': '', 'image': null},
    'member': null,
    'totals': {
      'meals': {'total': 0.0, 'days': 0, 'rate': 10.0, 'cost': 0.0},
      'deposits': {'credit': 0.0, 'debit': 0.0, 'net': 0.0, 'entries': 0},
      'shopping': {'total': 0.0, 'entries': 0},
      'remaining': 0.0,
    },
  },
};

class _Repository implements SeasonSummaryRepository {
  bool fail = false;

  @override
  ResultFuture<SeasonOverallEntity> getOverall() async => fail ? const Result.failure(error: 'This mess has no active season.') : Result.success(data: const SeasonOverallModel(_json).toEntity());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('parses the manager overview the backend returns', () {
    final overall = const SeasonOverallModel(_json).toEntity();
    expect(overall.totals.dueMembers, 1);
    expect(overall.totals.fundBalance, 250);
    expect(overall.totals.depositNet, 100);
    expect(overall.members.map((m) => m.member.name), ['Alice', 'Bob']);
    expect(overall.members.last.remaining, -40);
    expect(overall.members.last.member.id, '6');
    expect(overall.mine.messName, 'Green House');
    expect(overall.mine.member, isNull, reason: 'leadership without a personal membership');
  });

  test('the overall bloc loads once and keeps the last overview when a refresh fails', () async {
    final repository = _Repository();
    final bloc = SeasonOverallBloc(GetSeasonOverallUseCase(repository));
    addTearDown(bloc.close);

    bloc.add(const SeasonOverallLoaded());
    await bloc.stream.firstWhere((s) => s.status == SummaryLoadStatus.loaded);
    expect(bloc.state.overall?.members, hasLength(2));

    repository.fail = true;
    bloc.add(const SeasonOverallLoaded());
    await bloc.stream.firstWhere((s) => s.error != null);
    expect(bloc.state.status, SummaryLoadStatus.loaded);
    expect(bloc.state.overall?.members, hasLength(2));
  });

  test('a failed first load is an error state', () async {
    final repository = _Repository()..fail = true;
    final bloc = SeasonOverallBloc(GetSeasonOverallUseCase(repository));
    addTearDown(bloc.close);
    bloc.add(const SeasonOverallLoaded());
    await bloc.stream.firstWhere((s) => s.status == SummaryLoadStatus.failed);
    expect(bloc.state.overall, isNull);
  });
}
