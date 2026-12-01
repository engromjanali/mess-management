import 'package:mess_pilot/core/widgets/app_user_avatar.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/home/domain/entities/dashboard_entity.dart';
import 'package:mess_pilot/features/home/presentation/widgets/dashboard_formatters.dart';

/// Manager-only breakdown of every member's deposit / meal / remaining.
///
/// Collapsed by default to the first few rows with a "Show more" toggle,
/// mirroring the legacy first screen's see-more behaviour.
class MemberStatsTable extends StatefulWidget {
  const MemberStatsTable({required this.members, required this.mealRate, super.key});

  final List<MemberStatEntity> members;
  final double mealRate;

  @override
  State<MemberStatsTable> createState() => _MemberStatsTableState();
}

class _MemberStatsTableState extends State<MemberStatsTable> {
  static const _collapsedCount = 4;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final visible = _expanded ? widget.members : widget.members.take(_collapsedCount).toList();
    final canToggle = widget.members.length > _collapsedCount;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackgroundColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
        border: Border.all(color: colors.borderColor.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildHeaderRow(context),
          Divider(height: 1, color: colors.dividerColor.withValues(alpha: 0.4)),
          if (widget.members.isEmpty)
            AppEmptyState(title: context.local.noMembers, icon: Icons.people_outline_rounded),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: Column(children: [for (var i = 0; i < visible.length; i++) _buildMemberRow(context, i, visible[i])]),
          ),
          if (canToggle)
            TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              icon: Icon(_expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded),
              label: Text(_expanded ? context.local.uiShowLess : context.local.uiShowAllMembers),
            ),
        ],
      ),
    );
  }

  Widget _buildHeaderRow(BuildContext context) {
    final colors = context.customThemeColors;
    final style = AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: Dimensions.paddingSizeDefault),
      child: Row(
        children: [
          SizedBox(width: 36, child: Text('#', style: style)),
          Expanded(flex: 5, child: Text(context.local.roleMember, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            flex: 3,
            child: Text(context.local.uiDeposit, style: style, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            flex: 2,
            child: Text(context.local.uiMeal, style: style, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            flex: 3,
            child: Text(context.local.uiRemaining, style: style, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberRow(BuildContext context, int index, MemberStatEntity m) {
    final colors = context.customThemeColors;
    final remaining = m.remaining(widget.mealRate);
    final remainingColor = remaining < -0.005 ? colors.errorColor : colors.successColor;

    final valueStyle = AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textPrimaryColor);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: Dimensions.paddingSizeDefault),
      child: Row(
        children: [
          AppUserAvatar(name: m.name, photoUrl: m.photoUrl, radius: 14),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            flex: 5,
            child: Text(
              m.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor),
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: Text(DashboardFormatters.taka(m.deposit), style: valueStyle, textAlign: TextAlign.end))),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            flex: 2,
            child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: Text(DashboardFormatters.number(m.meal), style: valueStyle, textAlign: TextAlign.end))),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: Text(
              DashboardFormatters.taka(remaining),
              textAlign: TextAlign.end,
              style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: remainingColor),
            ))),
          ),
        ],
      ),
    );
  }
}
