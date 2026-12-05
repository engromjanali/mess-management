import 'package:mess_pilot/core/helpers/api_date.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_summary_entity.dart';

/// Data-layer DTO for `GET /api/v1/user/season-summary`.
class SeasonSummaryModel {
  const SeasonSummaryModel(this._json);

  final Map<String, dynamic> _json;

  SeasonSummaryEntity toEntity() {
    final season = _json['season'] as Map<String, dynamic>? ?? const {};
    final mess = _json['mess'] as Map<String, dynamic>? ?? const {};
    final member = _json['member'] as Map<String, dynamic>?;
    final totals = _json['totals'] as Map<String, dynamic>? ?? const {};
    final meals = totals['meals'] as Map<String, dynamic>? ?? const {};
    final deposits = totals['deposits'] as Map<String, dynamic>? ?? const {};
    final shopping = totals['shopping'] as Map<String, dynamic>? ?? const {};
    return SeasonSummaryEntity(
      seasonName: season['name'] as String? ?? '',
      seasonStart: tryParseApiDay(season['start_date']),
      seasonEnd: tryParseApiDay(season['end_date']),
      seasonStatus: season['status'] as String? ?? 'running',
      messName: mess['name'] as String? ?? '',
      messAddress: mess['address'] as String? ?? '',
      member: member == null ? null : memberFromJson(member),
      totals: SummaryTotalsEntity(
        meals: _num(meals['total']),
        mealDays: (meals['days'] as num?)?.toInt() ?? 0,
        mealRate: _num(meals['rate']),
        mealCost: _num(meals['cost']),
        depositCredit: _num(deposits['credit']),
        depositDebit: _num(deposits['debit']),
        depositNet: _num(deposits['net']),
        shoppingTotal: _num(shopping['total']),
        shoppingEntries: (shopping['entries'] as num?)?.toInt() ?? 0,
        remaining: _num(totals['remaining']),
      ),
    );
  }

  /// The `member` object shared by the summary and the manager's member list.
  static SummaryMemberEntity memberFromJson(Map<String, dynamic> json) => SummaryMemberEntity(
    id: '${json['member_id']}',
    name: json['name'] as String? ?? '',
    photoUrl: json['photo'] as String?,
    role: json['role'] as String? ?? 'member',
    joinedAt: _moment(json['joined_at']),
    active: json['active'] as bool? ?? true,
  );

  static double _num(Object? value) => (value as num?)?.toDouble() ?? 0;

  static DateTime? _moment(Object? value) => value is String ? DateTime.tryParse(value)?.toLocal() : null;
}
