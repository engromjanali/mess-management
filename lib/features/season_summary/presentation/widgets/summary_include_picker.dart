import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';

/// Asks what the report should include (meals, deposits, shopping), all unticked
/// at first. A bottom sheet on phones and small tablets, a dialog on desktop.
/// Completes with the chosen sections, or null when dismissed.
class SummaryIncludePicker extends StatefulWidget {
  const SummaryIncludePicker({super.key});

  static Future<Set<SummarySection>?> show(BuildContext context) {
    final desktop = ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context);
    if (desktop) return showDialog<Set<SummarySection>>(context: context, builder: (_) => const Dialog(child: SizedBox(width: 420, child: SummaryIncludePicker())));
    return showModalBottomSheet<Set<SummarySection>>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => const SummaryIncludePicker());
  }

  @override
  State<SummaryIncludePicker> createState() => _SummaryIncludePickerState();
}

class _SummaryIncludePickerState extends State<SummaryIncludePicker> {
  final Set<SummarySection> _selected = {};

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final local = context.local;
    final labels = {SummarySection.meals: local.meals, SummarySection.deposits: local.deposits, SummarySection.costs: local.summaryShopping};
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(local.summaryInclude, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 18, color: colors.textPrimaryColor)),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            // Ticks or clears every section at once.
            CheckboxListTile(
              value: _selected.length == SummarySection.values.length,
              onChanged: (on) => setState(() => on == true ? _selected.addAll(SummarySection.values) : _selected.clear()),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(local.filterAll, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            for (final section in SummarySection.values)
              CheckboxListTile(
                value: _selected.contains(section),
                onChanged: (on) => setState(() => on == true ? _selected.add(section) : _selected.remove(section)),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(labels[section]!, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            FilledButton(onPressed: () => Navigator.of(context).pop({..._selected}), child: Text(local.summaryPreview)),
          ],
        ),
      ),
    );
  }
}
