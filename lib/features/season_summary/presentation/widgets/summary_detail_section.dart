import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';

/// A section that starts open and can be collapsed. It asks for its records as
/// soon as it appears, then shows [pageSize] at a time with a "Load more" button.
class SummaryDetailSection<T> extends StatefulWidget {
  const SummaryDetailSection({required this.title, required this.icon, required this.detail, required this.onOpen, required this.itemBuilder, super.key});

  /// How many records show at first, and how many each "Load more" adds.
  static const int pageSize = 10;

  final String title;
  final IconData icon;
  final SummaryDetail<T> detail;

  /// Called when the section appears or is expanded again; the bloc ignores repeats.
  final VoidCallback onOpen;
  final Widget Function(BuildContext context, T item) itemBuilder;

  @override
  State<SummaryDetailSection<T>> createState() => _SummaryDetailSectionState<T>();
}

class _SummaryDetailSectionState<T> extends State<SummaryDetailSection<T>> {
  int _visible = SummaryDetailSection.pageSize;

  @override
  void initState() {
    super.initState();
    widget.onOpen();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    // A Material (not a coloured box) so the tile's ink and splashes stay visible.
    return Material(
      color: colors.cardBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge), side: BorderSide(color: colors.borderColor)),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: context.theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          leading: Icon(widget.icon, color: colors.primaryColor),
          title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 15, color: colors.textPrimaryColor)),
          subtitle: Text(context.local.uiDetails, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: 12, color: colors.textSecondaryColor)),
          onExpansionChanged: (open) {
            if (open) widget.onOpen();
          },
          childrenPadding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, 0, Dimensions.paddingSizeLarge, Dimensions.paddingSizeDefault),
          children: [_body(context)],
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final colors = context.customThemeColors;
    final detail = widget.detail;
    switch (detail.status) {
      case SummaryLoadStatus.idle:
      case SummaryLoadStatus.loading:
        return const Padding(padding: EdgeInsets.all(Dimensions.paddingSizeLarge), child: Center(child: AppLoader()));
      case SummaryLoadStatus.failed:
        return AppErrorState(error: detail.error ?? '', onRetry: widget.onOpen);
      case SummaryLoadStatus.loaded:
        if (detail.items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: Center(child: Text(context.local.summaryNoRecords, style: AppTextStyles.sfProRoundedMedium.copyWith(color: colors.textSecondaryColor))),
          );
        }
        final shown = detail.items.take(_visible).toList();
        return Column(
          children: [
            for (final item in shown) widget.itemBuilder(context, item),
            if (detail.items.length > shown.length) Padding(padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall), child: OutlinedButton(onPressed: () => setState(() => _visible += SummaryDetailSection.pageSize), child: Text(context.local.summaryLoadMore))),
          ],
        );
    }
  }
}
