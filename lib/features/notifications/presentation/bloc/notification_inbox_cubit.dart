import 'package:injectable/injectable.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_entity.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_open_entity.dart';
import 'package:mess_pilot/features/notifications/presentation/bloc/notification_inbox_state.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mess_pilot/core/notifications/notification_unread_service.dart';

@injectable
class NotificationInboxCubit extends Cubit<NotificationInboxState> {
  NotificationInboxCubit(this._getNotifications, this._openNotification, this._markAllRead, {@factoryParam this.noticeId}) : super(const NotificationInboxState());

  final GetNotificationsUseCase _getNotifications;
  final OpenNotificationUseCase _openNotification;
  final MarkAllNotificationsReadUseCase _markAllRead;

  /// Limits the list to one notice (links sent by older servers).
  final String? noticeId;
  final _cancelToken = CancelToken();

  Future<void> load({bool more = false}) async {
    _emit(NotificationInboxState(items: state.items, next: state.next, openingId: state.openingId));
    final result = await _getNotifications(GetNotificationsParams(before: more ? state.next : null, noticeId: noticeId, cancelToken: _cancelToken));
    result.when(
      success: (success) => _emit(NotificationInboxState(items: [if (more) ...state.items, ...success.data.items], loading: false, next: success.data.next, openingId: state.openingId)),
      failure: (failure) => _emit(NotificationInboxState(items: state.items, loading: false, failure: failure.error, next: state.next, openingId: state.openingId)),
    );
  }

  /// Opens [id] and lets [handle] act on the answer; it calls `showing` once
  /// there is something to look at, which stops the progress on the entry.
  /// Ignored while another one is being opened. Errors are thrown to the caller.
  Future<void> open(int id, Future<void> Function(NotificationOpenResult result, void Function() showing) handle) async {
    if (state.openingId != null) return;
    _emit(_with(openingId: id));
    try {
      final response = await _openNotification(OpenNotificationParams(id: id, cancelToken: _cancelToken));
      if (isClosed) return;
      if (response.error case final error?) throw error;
      final result = response.data!;
      _emit(_with(openingId: id, items: [for (final item in state.items) item.id == id ? item.markedRead() : item]));
      unawaited(NotificationUnreadService.instance.refresh());
      await handle(result, () => _emit(_with(openingId: null)));
    } finally {
      _emit(_with(openingId: null));
    }
  }

  /// Errors are thrown to the caller.
  Future<void> markAllRead() async {
    final response = await _markAllRead(const NoParams());
    if (response.error case final error?) throw error;
    _emit(_with(openingId: state.openingId, items: [for (final item in state.items) item.markedRead()]));
    unawaited(NotificationUnreadService.instance.refresh());
  }

  NotificationInboxState _with({required int? openingId, List<AppNotification>? items}) =>
      NotificationInboxState(items: items ?? state.items, loading: state.loading, failure: state.failure, next: state.next, openingId: openingId);

  // The screen can be left while a request or a season switch is running.
  void _emit(NotificationInboxState next) {
    if (!isClosed) emit(next);
  }

  @override
  Future<void> close() {
    _cancelToken.cancel();
    return super.close();
  }
}
