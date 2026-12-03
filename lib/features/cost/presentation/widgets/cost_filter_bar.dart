import 'package:mess_pilot/core/widgets/date_scope_filter_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/widgets/member_dropdown_item.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/presentation/widgets/cost_formatters.dart';

enum CostViewMode { byMember, mine }

enum CostDateFilter { allTime, day, range }

/// Compact filter controls for the cost view.
///
/// `[All members ▾] [Mine]` on the left, the date-scope filter button on the
/// far right. The member chip opens the member picker; the filter button
/// opens the shared All time / Day / Range picker. The date scope combines
/// with whatever member / mine selection is active.
class CostFilterBar extends StatelessWidget {
  const CostFilterBar({
    required this.mode,
    required this.members,
    required this.selectedMember,
    required this.dateFilter,
    required this.selectedDate,
    required this.selectedRange,
    required this.onModeChanged,
    required this.onMemberChanged,
    required this.onDateFilterChanged,
    required this.onDateChanged,
    required this.onRangeChanged,
    super.key,
  });

  final CostViewMode mode;
  final List<CostMemberEntity> members;
  final CostMemberEntity? selectedMember;
  final CostDateFilter dateFilter;
  final DateTime selectedDate;
  final DateTimeRange? selectedRange;

  final ValueChanged<CostViewMode> onModeChanged;
  final ValueChanged<CostMemberEntity?> onMemberChanged;
  final ValueChanged<CostDateFilter> onDateFilterChanged;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<DateTimeRange> onRangeChanged;

  String _scopeLabel(BuildContext context) => switch (dateFilter) {
    CostDateFilter.allTime => context.local.uiFilter,
    CostDateFilter.day => CostFormatters.shortDate(selectedDate),
    CostDateFilter.range => selectedRange == null ? context.local.range : CostFormatters.rangeLabel(selectedRange!.start, selectedRange!.end),
  };

  Future<void> _pickScope(BuildContext context) async {
    final picked = await showDateScopeFilter(
      context,
      scope: switch (dateFilter) {
        CostDateFilter.allTime => DateScope.allTime,
        CostDateFilter.day => DateScope.day,
        CostDateFilter.range => DateScope.range,
      },
      day: dateFilter == CostDateFilter.day ? selectedDate : null,
      range: dateFilter == CostDateFilter.range ? selectedRange : null,
      dayLabel: dateFilter == CostDateFilter.day ? CostFormatters.shortDate(selectedDate) : null,
      rangeLabel: dateFilter == CostDateFilter.range && selectedRange != null ? CostFormatters.rangeLabel(selectedRange!.start, selectedRange!.end) : null,
    );
    if (picked == null || !context.mounted) return;
    switch (picked.scope) {
      case DateScope.allTime:
        onDateFilterChanged(CostDateFilter.allTime);
      case DateScope.day:
        onDateChanged(picked.day!);
      case DateScope.range:
        onRangeChanged(picked.range!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final byMember = mode == CostViewMode.byMember;
    final mine = mode == CostViewMode.mine;

    // The member picker and the mine toggle. On phones they scroll when a
    // member name is too long; the filter button stays pinned at the right.
    final chips = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MemberMenuChip(
          members: members,
          selectedMember: selectedMember,
          selected: byMember,
          onSelected: (member) => onMemberChanged(member),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        _SelectChip(
          label: context.local.mine,
          icon: Icons.account_circle_outlined,
          selected: mine,
          onTap: () => onModeChanged(CostViewMode.mine),
        ),
      ],
    );

    // Costs support any member / mine + date combination, so the filter
    // button stays available in both modes.
    return LayoutBuilder(
      builder: (context, constraints) {
        final scrollable = constraints.maxWidth <= ResponsiveHelper.mobile;
        return Row(
          children: [
            Expanded(child: scrollable ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: chips) : Align(alignment: Alignment.centerLeft, child: chips)),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            _SelectChip(
              label: _scopeLabel(context),
              icon: Icons.tune_rounded,
              selected: dateFilter != CostDateFilter.allTime,
              radius: Dimensions.radiusDefault,
              onTap: () => _pickScope(context),
            ),
          ],
        );
      },
    );
  }
}

/// A small selectable pill, or a rectangle when [radius] is passed.
class _SelectChip extends StatelessWidget {
  const _SelectChip({required this.label, required this.selected, required this.onTap, this.icon, this.radius = Dimensions.radiusExtraLarge});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final fg = selected ? colors.primaryColor : colors.textSecondaryColor;

    return Material(
      color: selected ? colors.primaryColor.withValues(alpha: 0.12) : colors.cardBackgroundColor,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: Dimensions.buttonHeightSmall,
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: selected ? colors.primaryColor : colors.borderColor, width: selected ? 1.4 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: Dimensions.iconSizeSmall, color: fg), const SizedBox(width: Dimensions.paddingSizeExtraSmall)],
              Text(
                label,
                style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A pill that opens a member menu (incl. an "All members" entry).
class _MemberMenuChip extends StatelessWidget {
  const _MemberMenuChip({required this.members, required this.selectedMember, required this.onSelected, required this.selected});

  final List<CostMemberEntity> members;
  final CostMemberEntity? selectedMember;
  final ValueChanged<CostMemberEntity?> onSelected;

  /// Whether the member view is the active mode (the chip dims in "mine" mode).
  final bool selected;

  static const String _allMembers = '__all_members__';

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final label = selectedMember?.name ?? context.local.uiAllMembers;
    final fg = selected ? colors.primaryColor : colors.textSecondaryColor;

    return PopupMenuButton<String>(
      tooltip: context.local.uiFilterByMember,
      onSelected: (value) {
        if (value == _allMembers) {
          onSelected(null);
        } else {
          final found = members.where((m) => m.id == value).firstOrNull;
          onSelected(found);
        }
      },
      position: PopupMenuPosition.under,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      itemBuilder: (context) => [
        PopupMenuItem<String>(value: _allMembers, child: Text(context.local.uiAllMembers)),
        const PopupMenuDivider(),
        for (final m in members) PopupMenuItem<String>(value: m.id, child: MemberDropdownItem(name: m.name, photoUrl: m.photoUrl)),
      ],
      child: Container(
        height: Dimensions.buttonHeightSmall,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          color: selected ? colors.primaryColor.withValues(alpha: 0.12) : colors.cardBackgroundColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
          border: Border.all(color: selected ? colors.primaryColor : colors.borderColor, width: 1.4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.groups_rounded, size: Dimensions.iconSizeSmall, color: fg),
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: fg),
              ),
            ),
            Icon(Icons.arrow_drop_down_rounded, size: Dimensions.iconSizeSmall, color: fg),
          ],
        ),
      ),
    );
  }
}
