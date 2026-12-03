import 'package:mess_pilot/core/helpers/date_time_picker_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';

/// The date scope options every filtered list shares.
enum DateScope { allTime, day, range }

/// A picked date scope: the [scope] plus the day / range it points at.
class DateScopeSelection {
  const DateScopeSelection({required this.scope, this.day, this.range});

  final DateScope scope;
  final DateTime? day;
  final DateTimeRange? range;
}

/// The shared "All time / Day / Range" filter: a bottom sheet on phones and
/// tablets, a dialog on desktop. Picking Day / Range chains straight into the
/// app's date picker; dismissing that keeps the sheet open so the user can
/// back out. Returns null when dismissed without a pick.
Future<DateScopeSelection?> showDateScopeFilter(
  BuildContext context, {
  required DateScope scope,
  DateTime? day,
  DateTimeRange? range,
  String? dayLabel,
  String? rangeLabel,
}) {
  final child = _DateScopeSheet(scope: scope, day: day, range: range, dayLabel: dayLabel, rangeLabel: rangeLabel);
  // The dialog needs the Dialog's Material for the tile ink; the modal
  // bottom sheet brings its own.
  if (ResponsiveHelper.isDesktop(context)) {
    return context.showCustomDialog(
      child: Dialog(
        backgroundColor: context.theme.scaffoldBackgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusExtra2Large)),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: child),
      ),
    );
  }
  return context.showCustomBottomSheet(child: child);
}

class _DateScopeSheet extends StatefulWidget {
  const _DateScopeSheet({required this.scope, required this.day, required this.range, this.dayLabel, this.rangeLabel});

  final DateScope scope;
  final DateTime? day;
  final DateTimeRange? range;
  final String? dayLabel;
  final String? rangeLabel;

  @override
  State<_DateScopeSheet> createState() => _DateScopeSheetState();
}

class _DateScopeSheetState extends State<_DateScopeSheet> {
  Future<void> _pickDay() async {
    final picked = await AppDateTimePicker.pickDate(
      context,
      initial: widget.day ?? DateTime.now(),
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked == null || !mounted) return;
    Navigator.of(context).pop(DateScopeSelection(scope: DateScope.day, day: picked));
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await AppDateTimePicker.pickDateRange(
      context,
      initial: widget.range,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null || !mounted) return;
    Navigator.of(context).pop(DateScopeSelection(scope: DateScope.range, range: picked));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Padding(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                decoration: BoxDecoration(color: colors.primaryColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
                child: Icon(Icons.tune_rounded, size: Dimensions.iconSizeSmall, color: colors.primaryColor),
              ),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Text(context.local.uiFilter, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeOverLarge, color: colors.textPrimaryColor)),
            ],
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),
          _ScopeTile(
            icon: Icons.all_inclusive_rounded,
            label: context.local.allTime,
            selected: widget.scope == DateScope.allTime,
            onTap: () => Navigator.of(context).pop(const DateScopeSelection(scope: DateScope.allTime)),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          _ScopeTile(
            icon: Icons.event_rounded,
            label: context.local.day,
            subtitle: widget.scope == DateScope.day ? widget.dayLabel : null,
            selected: widget.scope == DateScope.day,
            onTap: _pickDay,
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          _ScopeTile(
            icon: Icons.date_range_rounded,
            label: context.local.range,
            subtitle: widget.scope == DateScope.range ? widget.rangeLabel : null,
            selected: widget.scope == DateScope.range,
            onTap: _pickRange,
          ),
          SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
        ],
      ),
    );
  }
}

/// One selectable scope row.
class _ScopeTile extends StatelessWidget {
  const _ScopeTile({required this.icon, required this.label, required this.selected, required this.onTap, this.subtitle});

  final IconData icon;
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final fg = selected ? colors.primaryColor : colors.textPrimaryColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          color: selected ? colors.primaryColor.withValues(alpha: 0.12) : colors.cardBackgroundColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
          border: Border.all(color: selected ? colors.primaryColor : colors.borderColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(icon, size: Dimensions.iconSizeDefault, color: fg),
            const SizedBox(width: Dimensions.paddingSizeDefault),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: fg)),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor)),
                ],
              ),
            ),
            if (selected) Icon(Icons.check_rounded, size: Dimensions.iconSizeDefault, color: colors.primaryColor),
          ],
        ),
      ),
    );
  }
}
