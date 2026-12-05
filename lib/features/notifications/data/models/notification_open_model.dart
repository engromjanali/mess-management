import 'package:mess_pilot/features/notifications/domain/entities/notification_open_entity.dart';

/// Reads the answer of the open endpoint.
class NotificationOpenModel {
  const NotificationOpenModel._();

  static NotificationOpenResult fromJson(Map<String, dynamic> json) => NotificationOpenResult(
    status: switch (json['status']) {
      'ready' => NotificationOpenStatus.ready,
      'change_season' => NotificationOpenStatus.changeSeason,
      _ => NotificationOpenStatus.unavailable,
    },
    type: json['type'] as String? ?? '',
    params: json['params'] as Map<String, dynamic>? ?? const {},
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    route: json['route'] as String?,
    reason: json['reason'] as String?,
    membershipId: json['membership_id'] as int?,
    messId: json['mess_id'] as int?,
    seasonId: json['season_id'] as int?,
    messName: json['mess_name'] as String?,
    seasonName: json['season_name'] as String?,
  );
}
