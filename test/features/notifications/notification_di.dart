import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/features/notifications/data/datasources/remote/notification_remote_data_source_impl.dart';
import 'package:mess_pilot/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:mess_pilot/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:mess_pilot/features/notifications/presentation/bloc/notification_inbox_cubit.dart';

/// Registers [api] and the notification layers on top of it, as the app does.
void registerNotifications(ApiClient api) {
  final repository = NotificationRepositoryImpl(NotificationRemoteDataSourceImpl(api));
  getIt
    ..registerSingleton<ApiClient>(api)
    ..registerSingleton(HasUnreadNotificationsUseCase(repository))
    ..registerSingleton(GetPushSettingsUseCase(repository))
    ..registerSingleton(SetPushSettingUseCase(repository))
    ..registerFactoryParam<NotificationInboxCubit, String?, void>((noticeId, _) => NotificationInboxCubit(GetNotificationsUseCase(repository), OpenNotificationUseCase(repository), MarkAllNotificationsReadUseCase(repository), noticeId: noticeId));
}
