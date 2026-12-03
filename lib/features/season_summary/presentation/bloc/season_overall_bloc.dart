import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_overall_entity.dart';
import 'package:mess_pilot/features/season_summary/domain/usecases/get_season_overall_usecase.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';

/// Loads the manager's season overview (totals and every member's balance).
class SeasonOverallLoaded {
  const SeasonOverallLoaded({this.done});

  /// Completed once loading ends, so pull-to-refresh knows when to stop spinning.
  final Completer<void>? done;
}

class SeasonOverallState extends Equatable {
  const SeasonOverallState({this.status = SummaryLoadStatus.idle, this.overall, this.error});

  final SummaryLoadStatus status;
  final SeasonOverallEntity? overall;
  final Object? error;

  @override
  List<Object?> get props => [status, overall, error];
}

@injectable
class SeasonOverallBloc extends Bloc<SeasonOverallLoaded, SeasonOverallState> {
  SeasonOverallBloc(this._getOverall) : super(const SeasonOverallState()) {
    on<SeasonOverallLoaded>(_onLoaded);
  }

  final GetSeasonOverallUseCase _getOverall;

  Future<void> _onLoaded(SeasonOverallLoaded event, Emitter<SeasonOverallState> emit) async {
    try {
      if (state.overall == null) emit(const SeasonOverallState(status: SummaryLoadStatus.loading));
      switch (await _getOverall(const NoParams())) {
        case Success(:final data):
          emit(SeasonOverallState(status: SummaryLoadStatus.loaded, overall: data));
        case Failure(:final error):
          // Keep showing the last overview when a refresh fails.
          emit(SeasonOverallState(status: state.overall == null ? SummaryLoadStatus.failed : SummaryLoadStatus.loaded, overall: state.overall, error: error));
      }
    } finally {
      event.done?.complete();
    }
  }
}
