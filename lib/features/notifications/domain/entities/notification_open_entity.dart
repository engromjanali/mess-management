enum NotificationOpenStatus { ready, changeSeason, unavailable }

/// What the server says a tapped notification leads to.
class NotificationOpenResult {
  const NotificationOpenResult({required this.status, required this.title, required this.description, this.type = '', this.params = const {}, this.route, this.reason, this.membershipId, this.messId, this.seasonId, this.messName, this.seasonName});

  final NotificationOpenStatus status;
  final String type;
  final Map<String, dynamic> params;
  final String title;
  final String description;
  final String? route;

  /// Why it is unavailable, in words for the user.
  final String? reason;

  /// Null for a manager who has no membership in the season.
  final int? membershipId;
  final int? messId;
  final int? seasonId;
  final String? messName;
  final String? seasonName;
}
