import 'dart:typed_data';

import 'package:mess_pilot/core/errors/exceptions.dart';
import 'package:mess_pilot/features/membership/data/membership_api_service.dart';
import 'package:mess_pilot/features/membership/domain/entities/membership_status_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class MembershipState {
  const MembershipState();
}

class MembershipLoading extends MembershipState {
  const MembershipLoading();
}

class MembershipLoaded extends MembershipState {
  const MembershipLoaded(this.status);
  final MembershipStatusEntity status;
}

class MembershipError extends MembershipState {
  const MembershipError(this.message);
  final String message;
}

class MembershipCubit extends Cubit<MembershipState> {
  MembershipCubit(this._service) : super(const MembershipLoading());

  final MembershipApiService _service;

  Future<void> load() async {
    final cached = _service.getCachedStatus();
    if (cached != null) {
      emit(MembershipLoaded(cached));
    } else {
      emit(const MembershipLoading());
    }

    try {
      final status = await _service.getStatus();
      emit(MembershipLoaded(status));
    } catch (e) {
      if (state is! MembershipLoaded) {
        emit(MembershipError(_message(e, 'Could not load your mess membership. Please try again.')));
      }
    }
  }

  /// Drops the previous account's memberships from memory.
  void reset() {
    _service.clearCachedStatus();
    emit(const MembershipLoading());
  }

  Future<void> switchMembership(MembershipSummaryEntity membership) async {
    await _service.switchMembership(membership);
    await load();
  }

  /// [switchMembership] for a season known only by its ids.
  Future<void> switchSeason({required int? membershipId, required int messId, required int seasonId}) async {
    await _service.switchSeason(membershipId: membershipId, messId: messId, seasonId: seasonId);
    await load();
  }

  Future<void> joinInvite(String code) async {
    if (code.trim().isEmpty) return;
    try {
      await _service.joinInvite(code.trim());
      await load();
    } catch (e) {
      emit(MembershipError(_message(e, 'The invite is invalid, expired, or cannot be used by this account.')));
    }
  }

  Future<void> requestJoin(int messId) async {
    try {
      await _service.requestJoin(messId);
      await load();
    } catch (e) {
      emit(MembershipError(_message(e, 'Could not send the join request. It may already be pending.')));
    }
  }

  Future<MessPageEntity> getAvailableMesses({required int page, required int limit, String search = ''}) => _service.getAvailableMesses(page: page, limit: limit, search: search);

  Future<void> createMess({required String name, required String address, required String seasonName, Uint8List? imageBytes, String? imageName}) async {
    if (name.trim().isEmpty || seasonName.trim().isEmpty) return;
    try {
      await _service.createMess(name: name.trim(), address: address.trim(), seasonName: seasonName.trim(), imageBytes: imageBytes, imageName: imageName);
      await load();
    } catch (e) {
      emit(MembershipError(_message(e, 'Could not create the mess. Please check the details and try again.')));
    }
  }

  /// Backend message when the API returned one, otherwise [fallback].
  String _message(Object error, String fallback) => switch (error) {
    ServerException(:final message) || NoInternetException(:final message) || RequestTimeoutException(:final message) || UnauthorizedException(:final message) => message,
    _ => fallback,
  };
}
