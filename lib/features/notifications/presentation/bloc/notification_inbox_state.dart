import 'package:mess_pilot/features/notifications/domain/entities/notification_entity.dart';

class NotificationInboxState {
  const NotificationInboxState({this.items = const [], this.loading = true, this.failure, this.next, this.openingId});

  final List<AppNotification> items;
  final bool loading;

  /// The last load error, null when it succeeded.
  final Object? failure;
  final int? next;

  /// The notification being opened; others can't be tapped meanwhile.
  final int? openingId;
}
