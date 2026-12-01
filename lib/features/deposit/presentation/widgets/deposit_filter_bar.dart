import 'package:mess_pilot/core/widgets/date_scope_filter_sheet.dart';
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
/// `[All members ▾] [Mine]` on the left, the date-scope filter button on the
/// far right. The member chip opens the member picker; the filter button
/// opens the shared All time / Day / Range picker, which narrows the member
/// view further.
class DepositFilterBar extends StatelessWidget {
  const DepositFilterBar({required this.mode, required this.members, required this.selectedMember, required this.dateFilter, required this.selectedDate, required this.selectedRange, super.key});

  final DepositViewMode mode;
  final List<DepositMemberEntity> members;
  final DepositMemberEntity? selectedMember;
  final DepositDateFilter dateFilter;
  final DateTime selectedDate;
  final DateTimeRange? selectedRange;

  DepositBloc _bloc(BuildContext context) => context.read<DepositBloc>();

  String _scopeLabel(BuildContext context) => switch (dateFilter) {
    DepositDateFilter.allTime => context.local.uiFilter,
    DepositDateFilter.day => DepositFormatters.shortDate(selectedDate),
    DepositDateFilter.range => selectedRange == null ? context.local.range : DepositFormatters.rangeLabel(selectedRange!.start, selectedRange!.end),
  };

  Future<void> _pickScope(BuildContext context) async {
    final picked = await showDateScopeFilter(
      context,
      scope: switch (dateFilter) {
        DepositDateFilter.allTime => DateScope.allTime,
        DepositDateFilter.day => DateScope.day,
        DepositDateFilter.range => DateScope.range,
      },
      day: dateFilter == DepositDateFilter.day ? selectedDate : null,
      range: dateFilter == DepositDateFilter.range ? selectedRange : null,
      dayLabel: dateFilter == DepositDateFilter.day ? DepositFormatters.shortDate(selectedDate) : null,
      rangeLabel: dateFilter == DepositDateFilter.range && selectedRange != null ? DepositFormatters.rangeLabel(selectedRange!.start, selectedRange!.end) : null,
    );
    if (picked == null || !context.mounted) return;
    switch (picked.scope) {
      case DateScope.allTime:
        _bloc(context).add(const DepositEvent.changeDateFilter(DepositDateFilter.allTime));
      case DateScope.day:
        _bloc(context).add(DepositEvent.selectDate(picked.day!));
      case DateScope.range:
        _bloc(context).add(DepositEvent.selectRange(start: picked.range!.start, end: picked.range!.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final byMember = mode == DepositViewMode.byMember;
    final mine = mode == DepositViewMode.mine;

    // The member picker and the mine toggle. On phones they scroll when a
    // member name is too long; the filter button stays pinned at the right.
    final chips = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MemberMenuChip(
          members: members,
          selectedMember: selectedMember,
          selected: byMember,
          onSelected: (id) => _bloc(context).add(DepositEvent.selectMember(id)),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        _SelectChip(label: context.local.mine, icon: Icons.account_circle_outlined, selected: mine, onTap: () => _bloc(context).add(const DepositEvent.changeMode(DepositViewMode.mine))),
      ],
    );

    // "Mine" is the user's own flat list — the server's my-deposits endpoint
    // takes no date scope, so the filter button only exists on the member view.
    return LayoutBuilder(
      builder: (context, constraints) {
        final scrollable = constraints.maxWidth <= ResponsiveHelper.mobile;
        return Row(
          children: [
            Expanded(child: scrollable ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: chips) : Align(alignment: Alignment.centerLeft, child: chips)),
            if (byMember) ...[
              const SizedBox(width: Dimensions.paddingSizeSmall),
          _SelectChip(
            label: _scopeLabel(context),
            icon: Icons.tune_rounded,
            selected: dateFilter != DepositDateFilter.allTime,
            radius: Dimensions.radiusDefault,
            onTap: () => _pickScope(context),
          ),
            ],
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

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        height: Dimensions.buttonHeightSmall,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          color: selected ? colors.primaryColor.withValues(alpha: 0.12) : colors.cardBackgroundColor,
          borderRadius: BorderRadius.circular(radius),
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
  const _MemberMenuChip({required this.members, required this.selectedMember, required this.onSelected, required this.selected});

  final List<DepositMemberEntity> members;
  final DepositMemberEntity? selectedMember;
  final ValueChanged<String?> onSelected;

  /// Whether the member view is the active mode (the chip dims in "mine" mode).
  final bool selected;

  /// Sentinel for "all members". A `null` item value can't be used: PopupMenuButton
  /// treats a null result as a dismissed menu and never calls `onSelected`.
  static const String _allMembers = '__all_members__';

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final label = selectedMember?.name ?? context.local.uiAllMembers;
    final fg = selected ? colors.primaryColor : colors.textSecondaryColor;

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
