import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/features/season/domain/entities/season_entity.dart';
import 'package:mess_pilot/features/season/presentation/widgets/season_formatters.dart';
import 'package:mess_pilot/features/season/presentation/widgets/season_status_chip.dart';

/// One season row: name, dates, status, and Switch / Edit / End / Disable or
/// Enable / Delete actions — a button row on desktop / big tablets, a menu on
/// phones. All actions are hidden or disabled while [enabled] is false (busy).
class SeasonTile extends StatelessWidget {
  const SeasonTile({
    required this.season,
    required this.inUse,
    required this.enabled,
    required this.onSwitch,
    required this.onEdit,
    required this.onEnd,
    required this.onToggleDisabled,
    required this.onDelete,
    super.key,
  });

  final SeasonEntity season;
  final bool inUse;
  final bool enabled;
  final VoidCallback onSwitch;
  final VoidCallback onEdit;
  final VoidCallback onEnd;
  final VoidCallback onToggleDisabled;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final end = season.endDate;
    final canSwitch = !inUse && !season.disabled;
    final showActionMenu = ResponsiveHelper.isMobile(context) || ResponsiveHelper.isSmallTab(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeDefault, Dimensions.paddingSizeExtraSmall, Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: colors.surfaceColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        border: Border.all(color: inUse ? colors.primaryColor : colors.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  season.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.sfProRoundedSemiBold.copyWith(color: season.disabled ? colors.textHintColor : colors.textPrimaryColor),
                ),
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                Text(
                  '${end == null ? context.local.messSince(SeasonFormatters.date(season.startDate)) : context.local.seasonDates(SeasonFormatters.date(season.startDate), SeasonFormatters.date(end))}'
                  ' · ${context.local.seasonMemberCount(season.memberCount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.sfProRoundedRegular.copyWith(color: colors.textSecondaryColor, fontSize: Dimensions.fontSizeSmall),
                ),
                const SizedBox(height: Dimensions.paddingSizeSmall),
                Wrap(
                  spacing: Dimensions.paddingSizeExtraSmall,
                  runSpacing: Dimensions.paddingSizeExtraSmall,
                  children: [
                    if (inUse) const SeasonStatusChip(inUse: true),
                    SeasonStatusChip(status: season.status),
                  ],
                ),
              ],
            ),
          ),
          if (showActionMenu)
            PopupMenuButton<_SeasonAction>(
              enabled: enabled,
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
              onSelected: (action) => switch (action) {
                _SeasonAction.switchTo => onSwitch(),
                _SeasonAction.edit => onEdit(),
                _SeasonAction.end => onEnd(),
                _SeasonAction.toggleDisabled => onToggleDisabled(),
                _SeasonAction.delete => onDelete(),
              },
              itemBuilder: (context) => [
                if (canSwitch) _menuItem(_SeasonAction.switchTo, Icons.swap_horiz_rounded, context.local.switchMembership, iconColor: colors.primaryColor),
                _menuItem(_SeasonAction.edit, Icons.edit_outlined, context.local.edit, iconColor: colors.infoColor),
                if (season.endDate == null) _menuItem(_SeasonAction.end, Icons.flag_outlined, context.local.endSeason, iconColor: colors.warningColor),
                // The season in use can't be disabled; switch away first.
                if (!inUse) _menuItem(_SeasonAction.toggleDisabled, season.disabled ? Icons.check_circle_outline_rounded : Icons.block_rounded, season.disabled ? context.local.enable : context.local.disable, iconColor: season.disabled ? colors.successColor : colors.warningColor),
                _menuItem(_SeasonAction.delete, Icons.delete_outline_rounded, context.local.delete, color: colors.errorColor),
              ],
            ),
          if (!showActionMenu) ...[
            if (canSwitch) IconButton(tooltip: context.local.switchMembership, onPressed: enabled ? onSwitch : null, icon: Icon(Icons.swap_horiz_rounded, color: colors.primaryColor)),
            IconButton(tooltip: context.local.edit, onPressed: enabled ? onEdit : null, icon: Icon(Icons.edit_outlined, color: colors.infoColor)),
            if (season.endDate == null) IconButton(tooltip: context.local.endSeason, onPressed: enabled ? onEnd : null, icon: Icon(Icons.flag_outlined, color: colors.warningColor)),
            // The season in use can't be disabled; switch away first.
            if (!inUse) IconButton(tooltip: season.disabled ? context.local.enable : context.local.disable, onPressed: enabled ? onToggleDisabled : null, icon: Icon(season.disabled ? Icons.check_circle_outline_rounded : Icons.block_rounded, color: season.disabled ? colors.successColor : colors.warningColor)),
            IconButton(tooltip: context.local.delete, onPressed: enabled ? onDelete : null, icon: Icon(Icons.delete_outline_rounded, color: colors.errorColor)),
          ],
        ],
      ),
    );
  }

  PopupMenuItem<_SeasonAction> _menuItem(_SeasonAction value, IconData icon, String label, {Color? color, Color? iconColor}) => PopupMenuItem(
    value: value,
    child: Row(
      children: [
        Icon(icon, size: Dimensions.iconSizeSmall, color: iconColor ?? color),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Text(label, style: TextStyle(color: color)),
      ],
    ),
  );
}

enum _SeasonAction { switchTo, edit, end, toggleDisabled, delete }
