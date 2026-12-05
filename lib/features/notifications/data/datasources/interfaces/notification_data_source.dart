import 'package:dio/dio.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_open_entity.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_page_entity.dart';

/// Contract for any source of the notification inbox.
abstract class NotificationDataSource {
  Future<NotificationPage> list({int? before, String? noticeId, CancelToken? cancelToken});

  /// Marks [id] read and returns where it leads.
  Future<NotificationOpenResult> open(int id, {CancelToken? cancelToken});

  Future<void> markAllRead();

  Future<bool> hasUnread({CancelToken? cancelToken});

  /// Which kinds of notification are pushed: category -> on.
  Future<Map<String, bool>> pushSettings();

  Future<Map<String, bool>> setPush(String category, {required bool enabled});
}
