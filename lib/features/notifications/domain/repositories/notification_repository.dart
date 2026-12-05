import 'package:dio/dio.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_open_entity.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_page_entity.dart';

/// The notification inbox.
abstract class NotificationRepository {
  ResultFuture<NotificationPage> list({int? before, String? noticeId, CancelToken? cancelToken});

  /// Marks [id] read and returns where it leads.
  ResultFuture<NotificationOpenResult> open(int id, {CancelToken? cancelToken});

  ResultVoid markAllRead();

  ResultFuture<bool> hasUnread({CancelToken? cancelToken});

  /// Which kinds of notification are pushed: category -> on.
  ResultFuture<Map<String, bool>> pushSettings();

  ResultFuture<Map<String, bool>> setPush(String category, {required bool enabled});
}
