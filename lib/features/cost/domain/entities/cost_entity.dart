import 'package:equatable/equatable.dart';

/// A single line item within a Cost/cost entry — one product and its price.
class CostItemEntity extends Equatable {
  final String product;
  final double price;

  const CostItemEntity({required this.product, required this.price});

  @override
  List<Object?> get props => [product, price];
}

/// A member a Cost/cost entry can be recorded against.
class CostMemberEntity extends Equatable {
  final String? photoUrl;
  final String id;
  final String name;

  const CostMemberEntity({required this.id, required this.name, this.photoUrl});

  @override
  List<Object?> get props => [photoUrl, id, name];
}

/// One Cost/cost entry: who did the shopping, when, and the list of products
/// bought with their prices. The [total] is the sum of every line item.
class CostEntity extends Equatable {
  final String? personPhotoUrl;
  final String id;
  final String personId;
  final String personName;
  final DateTime date;
  final List<CostItemEntity> items;

  const CostEntity({required this.id, required this.personId, required this.personName, required this.date, required this.items, this.personPhotoUrl});

  /// Sum of every line item's price.
  double get total => items.fold<double>(0, (sum, i) => sum + i.price);

  int get itemCount => items.length;

  @override
  List<Object?> get props => [personPhotoUrl, id, personId, personName, date, items];
}

/// Which cost entries the server returns. Every field narrows the list; an
/// empty filter returns the whole season.
class CostFilter extends Equatable {
  /// Only entries shopped by this member (a membership id).
  final String? memberId;

  /// Only the signed-in user's own entries.
  final bool mine;

  /// A single day, or an inclusive [start]..[end] range (either end optional).
  final DateTime? date;
  final DateTime? start;
  final DateTime? end;

  const CostFilter({this.memberId, this.mine = false, this.date, this.start, this.end});

  static const empty = CostFilter();

  @override
  List<Object?> get props => [memberId, mine, date, start, end];
}

/// Totals of the returned entries, computed by the server.
class CostSummaryEntity extends Equatable {
  final double total;
  final int entries;
  final int items;

  const CostSummaryEntity({required this.total, required this.entries, required this.items});

  static const empty = CostSummaryEntity(total: 0, entries: 0, items: 0);

  /// Average amount of one entry.
  double get average => entries == 0 ? 0 : total / entries;

  @override
  List<Object?> get props => [total, entries, items];
}

/// The cost entries of one season (the active season) matching a [CostFilter],
/// newest first, with their [summary].
class CostSeasonEntity extends Equatable {
  final String seasonName;
  final List<CostEntity> costs;
  final CostSummaryEntity summary;

  const CostSeasonEntity({required this.seasonName, required this.costs, required this.summary});

  @override
  List<Object?> get props => [seasonName, costs, summary];
}
