import 'package:mess_pilot/core/widgets/date_scope_filter_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/fund/presentation/bloc/fund_bloc.dart';
import 'package:mess_pilot/features/fund/presentation/bloc/fund_date_filter.dart';
import 'package:mess_pilot/features/fund/presentation/bloc/fund_event.dart';
import 'package:mess_pilot/features/fund/presentation/widgets/fund_formatters.dart';

/// Compact date filter for the fund view.
///
/// Funds have no member dimension, so the only control is the date-scope
/// filter button on the far right: it opens the shared All time / Day /
/// Range picker.
class FundFilterBar extends StatelessWidget {
  const FundFilterBar({required this.dateFilter, required this.selectedDate, required this.selectedRange, super.key});

  final FundDateFilter dateFilter;
  final DateTime selectedDate;
  final DateTimeRange? selectedRange;

  FundBloc _bloc(BuildContext context) => context.read<FundBloc>();

  String _scopeLabel(BuildContext context) => switch (dateFilter) {
    FundDateFilter.allTime => context.local.uiFilter,
    FundDateFilter.day => FundFormatters.shortDate(selectedDate),
    FundDateFilter.range => selectedRange == null ? context.local.range : FundFormatters.rangeLabel(selectedRange!.start, selectedRange!.end),
  };

  Future<void> _pickScope(BuildContext context) async {
    final picked = await showDateScopeFilter(
      context,
      scope: switch (dateFilter) {
        FundDateFilter.allTime => DateScope.allTime,
        FundDateFilter.day => DateScope.day,
        FundDateFilter.range => DateScope.range,
      },
      day: dateFilter == FundDateFilter.day ? selectedDate : null,
      range: dateFilter == FundDateFilter.range ? selectedRange : null,
      dayLabel: dateFilter == FundDateFilter.day ? FundFormatters.shortDate(selectedDate) : null,
      rangeLabel: dateFilter == FundDateFilter.range && selectedRange != null ? FundFormatters.rangeLabel(selectedRange!.start, selectedRange!.end) : null,
    );
    if (picked == null || !context.mounted) return;
    switch (picked.scope) {
      case DateScope.allTime:
        _bloc(context).add(const FundEvent.changeDateFilter(FundDateFilter.allTime));
      case DateScope.day:
        _bloc(context).add(FundEvent.selectDate(picked.day!));
      case DateScope.range:
        _bloc(context).add(FundEvent.selectRange(start: picked.range!.start, end: picked.range!.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final selected = dateFilter != FundDateFilter.allTime;
    final fg = selected ? colors.primaryColor : colors.textSecondaryColor;

    return Align(
      alignment: Alignment.centerRight,
      child: InkWell(
        onTap: () => _pickScope(context),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        child: Container(
          height: Dimensions.buttonHeightSmall,
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            color: selected ? colors.primaryColor.withValues(alpha: 0.12) : colors.cardBackgroundColor,
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            border: Border.all(color: selected ? colors.primaryColor : colors.borderColor, width: 1.4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tune_rounded, size: Dimensions.iconSizeSmall, color: fg),
              const SizedBox(width: Dimensions.paddingSizeExtraSmall),
              Text(
                _scopeLabel(context),
                style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
