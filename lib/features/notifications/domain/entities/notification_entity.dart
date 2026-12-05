/// One entry of the notification inbox.
class AppNotification {
  const AppNotification({required this.id, required this.title, required this.description, required this.createdAt, required this.read, this.type = '', this.seasonName, this.params = const {}});

  final int id;

  /// What happened, e.g. `notice.created`.
  final String type;
  final String title;
  final String description;
  final String? seasonName;

  /// The values the text of this [type] is built from.
  final Map<String, dynamic> params;
  final DateTime createdAt;
  final bool read;

  AppNotification markedRead() => AppNotification(id: id, type: type, title: title, description: description, seasonName: seasonName, params: params, createdAt: createdAt, read: true);
}
