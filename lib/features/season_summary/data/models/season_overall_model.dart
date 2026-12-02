import 'package:mess_pilot/features/season_summary/data/models/season_summary_model.dart';
import 'package:mess_pilot/features/season_summary/domain/entities/season_overall_entity.dart';

/// Data-layer DTO for `GET /api/v1/admin/season-summary`.
class SeasonOverallModel {
  const SeasonOverallModel(this._json);

  final Map<String, dynamic> _json;

  SeasonOverallEntity toEntity() {
    final totals = _json['totals'] as Map<String, dynamic>? ?? const {};
    final deposits = totals['deposits'] as Map<String, dynamic>? ?? const {};
    final members = (_json['members'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
    return SeasonOverallEntity(
      totals: OverallTotalsEntity(
        members: (totals['members'] as num?)?.toInt() ?? 0,
        totalMeals: _num(totals['total_meals']),
        mealRate: _num(totals['meal_rate']),
        totalCost: _num(totals['total_cost']),
        depositNet: _num(deposits['net']),
        messBalance: _num(totals['mess_balance']),
        fundBalance: _num(totals['fund_balance']),
        dueMembers: (totals['due_members'] as num?)?.toInt() ?? 0,
      ),
      members: [
        for (final row in members)
          MemberBalanceEntity(member: SeasonSummaryModel.memberFromJson(row), meals: _num(row['meals']), mealCost: _num(row['meal_cost']), deposit: _num(row['deposit']), remaining: _num(row['remaining'])),
      ],
      mine: SeasonSummaryModel(<String, dynamic>{...(_json['mine'] as Map<String, dynamic>? ?? const {})}).toEntity(),
    );
  }

  static double _num(Object? value) => (value as num?)?.toDouble() ?? 0;
}
