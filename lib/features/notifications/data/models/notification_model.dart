import 'package:mess_pilot/features/notifications/domain/entities/notification_entity.dart';

/// Reads an inbox entry from the API.
class NotificationModel {
  const NotificationModel._();

  static AppNotification fromJson(Map<String, dynamic> json) => AppNotification(
    id: json['id'] as int,
    type: json['type'] as String? ?? '',
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    seasonName: json['season_name'] as String?,
    params: json['params'] as Map<String, dynamic>? ?? const {},
    createdAt: DateTime.parse(json['created_at'] as String),
    read: json['read'] == true,
  );
}
