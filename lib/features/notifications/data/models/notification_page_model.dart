import 'package:mess_pilot/features/notifications/data/models/notification_model.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_page_entity.dart';

/// Reads one page of the inbox from the API.
class NotificationPageModel {
  const NotificationPageModel._();

  static NotificationPage fromJson(Map<String, dynamic>? json) {
    final items = (json?['data'] as List? ?? []).cast<Map<String, dynamic>>();
    return NotificationPage(items: [for (final item in items) NotificationModel.fromJson(item)], next: json?['next'] as int?);
  }
}
