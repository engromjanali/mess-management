import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_open_entity.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_page_entity.dart';
import 'package:mess_pilot/features/notifications/domain/repositories/notification_repository.dart';

/// Which page of the inbox to load.
class GetNotificationsParams extends Equatable {
  const GetNotificationsParams({this.before, this.noticeId, this.cancelToken});

  final int? before;
  final String? noticeId;
  final CancelToken? cancelToken;

  @override
  List<Object?> get props => [before, noticeId, cancelToken];
}

/// Loads a page of the inbox.
@lazySingleton
class GetNotificationsUseCase implements UseCase<NotificationPage, GetNotificationsParams> {
  GetNotificationsUseCase(this._repository);

  final NotificationRepository _repository;

  @override
  ResultFuture<NotificationPage> call(GetNotificationsParams params) => _repository.list(before: params.before, noticeId: params.noticeId, cancelToken: params.cancelToken);
}

/// The notification being opened.
class OpenNotificationParams extends Equatable {
  const OpenNotificationParams({required this.id, this.cancelToken});

  final int id;
  final CancelToken? cancelToken;

  @override
  List<Object?> get props => [id, cancelToken];
}

/// Marks a notification read and asks where it leads.
@lazySingleton
class OpenNotificationUseCase implements UseCase<NotificationOpenResult, OpenNotificationParams> {
  OpenNotificationUseCase(this._repository);

  final NotificationRepository _repository;

  @override
  ResultFuture<NotificationOpenResult> call(OpenNotificationParams params) => _repository.open(params.id, cancelToken: params.cancelToken);
}

/// Marks every notification read.
@lazySingleton
class MarkAllNotificationsReadUseCase implements UseCase<void, NoParams> {
  MarkAllNotificationsReadUseCase(this._repository);

  final NotificationRepository _repository;

  @override
  ResultVoid call(NoParams params) => _repository.markAllRead();
}

/// Lets the unread check be abandoned.
class HasUnreadParams extends Equatable {
  const HasUnreadParams({this.cancelToken});

  final CancelToken? cancelToken;

  @override
  List<Object?> get props => [cancelToken];
}

/// Whether anything is unread.
@lazySingleton
class HasUnreadNotificationsUseCase implements UseCase<bool, HasUnreadParams> {
  HasUnreadNotificationsUseCase(this._repository);

  final NotificationRepository _repository;

  @override
  ResultFuture<bool> call(HasUnreadParams params) => _repository.hasUnread(cancelToken: params.cancelToken);
}

/// Which kinds of notification are pushed.
@lazySingleton
class GetPushSettingsUseCase implements UseCase<Map<String, bool>, NoParams> {
  GetPushSettingsUseCase(this._repository);

  final NotificationRepository _repository;

  @override
  ResultFuture<Map<String, bool>> call(NoParams params) => _repository.pushSettings();
}

/// One push switch.
class SetPushSettingParams extends Equatable {
  const SetPushSettingParams({required this.category, required this.enabled});

  final String category;
  final bool enabled;

  @override
  List<Object?> get props => [category, enabled];
}

/// Turns the push of one kind on or off.
@lazySingleton
class SetPushSettingUseCase implements UseCase<Map<String, bool>, SetPushSettingParams> {
  SetPushSettingUseCase(this._repository);

  final NotificationRepository _repository;

  @override
  ResultFuture<Map<String, bool>> call(SetPushSettingParams params) => _repository.setPush(params.category, enabled: params.enabled);
}
