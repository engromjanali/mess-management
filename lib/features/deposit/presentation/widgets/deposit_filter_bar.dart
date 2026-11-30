import 'package:mess_pilot/core/helpers/date_time_picker_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/widgets/member_dropdown_item.dart';
import 'package:mess_pilot/features/deposit/domain/entities/deposit_entity.dart';
import 'package:mess_pilot/features/deposit/presentation/bloc/deposit_bloc.dart';
import 'package:mess_pilot/features/deposit/presentation/bloc/deposit_event.dart';
import 'package:mess_pilot/features/deposit/presentation/bloc/deposit_view_mode.dart';
import 'package:mess_pilot/features/deposit/presentation/widgets/deposit_formatters.dart';

/// Compact filter controls for the admin deposit view.
///
/// On phones the chips form a single horizontally scrollable row; on tablet /
/// desktop they wrap onto multiple rows when needed:
///   `[By member] [By date]` then the contextual selector
///   (member picker, or `All time / Day / Range`).
class DepositFilterBar extends StatelessWidget {
  const DepositFilterBar({required this.mode, required this.members, required this.selectedMember, required this.dateFilter, required this.selectedDate, required this.selectedRange, super.key});

  final DepositViewMode mode;
  final List<DepositMemberEntity> members;
  final DepositMemberEntity? selectedMember;
  final DepositDateFilter dateFilter;
  final DateTime selectedDate;
  final DateTimeRange? selectedRange;

  DepositBloc _bloc(BuildContext context) => context.read<DepositBloc>();

  Future<void> _pickDay(BuildContext context) async {
    final picked = await AppDateTimePicker.pickDate(context, initial: selectedDate, firstDate: DateTime(selectedDate.year - 2), lastDate: DateTime(selectedDate.year + 2));
    if (picked != null && context.mounted) {
      _bloc(context).add(DepositEvent.selectDate(picked));
    }
  }

  Future<void> _pickRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await AppDateTimePicker.pickDateRange(context, initial: selectedRange, firstDate: DateTime(now.year - 2), lastDate: DateTime(now.year + 2));
    if (picked != null && context.mounted) {
      _bloc(context).add(DepositEvent.selectRange(start: picked.start, end: picked.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final byMember = mode == DepositViewMode.byMember;
    final byDate = mode == DepositViewMode.byDate;

    final chips = <Widget>[
      // Mode selector.
      _SelectChip(label: context.local.uiByMember, icon: Icons.person_rounded, selected: byMember, onTap: () => _bloc(context).add(const DepositEvent.changeMode(DepositViewMode.byMember))),
      _SelectChip(label: context.local.uiByDate, icon: Icons.calendar_today_rounded, selected: byDate, onTap: () => _bloc(context).add(const DepositEvent.changeMode(DepositViewMode.byDate))),
      // A manager is also a member — let them list only their own deposits.
      _SelectChip(label: context.local.mine, icon: Icons.account_circle_outlined, selected: mode == DepositViewMode.mine, onTap: () => _bloc(context).add(const DepositEvent.changeMode(DepositViewMode.mine))),

      // A subtle divider between mode and its sub-filters.
      if (byMember || byDate) const _ChipDivider(),

      // Contextual sub-filter.
      if (byMember)
        _MemberMenuChip(members: members, selectedMember: selectedMember, onSelected: (id) => _bloc(context).add(DepositEvent.selectMember(id)))
      else if (byDate) ...[
        _SelectChip(label: context.local.allTime, selected: dateFilter == DepositDateFilter.allTime, onTap: () => _bloc(context).add(const DepositEvent.changeDateFilter(DepositDateFilter.allTime))),
        _SelectChip(
          label: dateFilter == DepositDateFilter.day ? DepositFormatters.shortDate(selectedDate) : context.local.day,
          icon: Icons.event_rounded,
          selected: dateFilter == DepositDateFilter.day,
          onTap: () => _pickDay(context),
        ),
        _SelectChip(
          label: dateFilter == DepositDateFilter.range && selectedRange != null ? DepositFormatters.rangeLabel(selectedRange!.start, selectedRange!.end) : context.local.range,
          icon: Icons.date_range_rounded,
          selected: dateFilter == DepositDateFilter.range,
          onTap: () => _pickRange(context),
        ),
      ],
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= ResponsiveHelper.mobile) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: Dimensions.paddingSizeSmall),
                  chips[i],
                ],
              ],
            ),
          );
        }
        return Wrap(
          spacing: Dimensions.paddingSizeSmall,
          runSpacing: Dimensions.paddingSizeSmall,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: chips,
        );
      },
    );
  }
}

/// A small selectable pill.
class _SelectChip extends StatelessWidget {
  const _SelectChip({required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final fg = selected ? colors.primaryColor : colors.textSecondaryColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
      child: Container(
        height: Dimensions.buttonHeight,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? colors.primaryColor.withValues(alpha: 0.12) : colors.cardBackgroundColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
          border: Border.all(color: selected ? colors.primaryColor : colors.borderColor, width: 1.4),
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
    );
  }
}

/// A pill that opens a member menu (incl. an "All members" entry).
class _MemberMenuChip extends StatelessWidget {
  const _MemberMenuChip({required this.members, required this.selectedMember, required this.onSelected});

  final List<DepositMemberEntity> members;
  final DepositMemberEntity? selectedMember;
  final ValueChanged<String?> onSelected;

  /// Sentinel for "all members". A `null` item value can't be used: PopupMenuButton
  /// treats a null result as a dismissed menu and never calls `onSelected`.
  static const String _allMembers = '__all_members__';

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final label = selectedMember?.name ?? context.local.uiAllMembers;

    return PopupMenuButton<String>(
      tooltip: context.local.uiFilterByMember,
      onSelected: (value) => onSelected(value == _allMembers ? null : value),
      position: PopupMenuPosition.under,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      itemBuilder: (context) => [
        PopupMenuItem<String>(value: _allMembers, child: Text(context.local.uiAllMembers)),
        const PopupMenuDivider(),
        for (final m in members) PopupMenuItem<String>(value: m.id, child: MemberDropdownItem(name: m.name, photoUrl: m.photoUrl)),
      ],
      child: Container(
        height: Dimensions.buttonHeight,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.primaryColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
          border: Border.all(color: colors.primaryColor, width: 1.4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.groups_rounded, size: Dimensions.iconSizeSmall, color: colors.primaryColor),
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.primaryColor),
              ),
            ),
            Icon(Icons.arrow_drop_down_rounded, size: Dimensions.iconSizeSmall, color: colors.primaryColor),
          ],
        ),
      ),
    );
  }
}

class _ChipDivider extends StatelessWidget {
  const _ChipDivider();

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
      color: colors.borderColor,
    );
  }
}
