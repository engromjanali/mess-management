import 'package:mess_pilot/features/notifications/domain/entities/notification_entity.dart';

/// A page of the inbox.
class NotificationPage {
  const NotificationPage({required this.items, this.next});

  final List<AppNotification> items;

  /// Cursor of the following page; null on the last one.
  final int? next;
}
