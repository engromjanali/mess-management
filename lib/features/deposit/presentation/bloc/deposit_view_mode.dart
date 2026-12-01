/// How the deposit list is currently filtered.
enum DepositViewMode {
  /// Admin: deposits for one selected member (or all members), optionally
  /// scoped further by a date filter.
  byMember,

  /// User: the signed-in user's own deposits only.
  mine,
}

/// The date scope applied on top of the member selection.
enum DepositDateFilter {
  /// No date constraint — every deposit.
  allTime,

  /// A single calendar day.
  day,

  /// A custom inclusive date range.
  range;

  String get label => switch (this) {
    DepositDateFilter.allTime => 'All time',
    DepositDateFilter.day => 'Day',
    DepositDateFilter.range => 'Range',
  };
}
