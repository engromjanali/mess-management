import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_header_row.dart';

/// Plain (non-sliver) section heading used by the tablet & desktop dashboards.
///
/// Visually matches [PinnedSectionHeader] — accent bar, optional icon, bold
/// title and an optional trailing widget — but lives inline in a [Column].
class SectionTitle extends StatelessWidget {
  const SectionTitle({required this.title, this.icon, this.trailing, super.key, this.showViewAll = false, this.toolTipsLabel, this.viewAllAction});

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final bool showViewAll;
  final String? toolTipsLabel;
  final Function()? viewAllAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
      child: Row(
        children: [
          Expanded(child: SectionHeaderRow(title: title, icon: icon, trailing: trailing)),
          if(showViewAll) Row(
            children: [
              if(ResponsiveHelper.isDesktop(context)) Text(context.local.viewAll, style:AppTextStyles.sfProRoundedMedium.copyWith(color: colors.textSecondaryColor),),
              IconButton(
                tooltip: toolTipsLabel,
                onPressed: viewAllAction,
                iconSize: 30,
                icon: Icon(Icons.arrow_circle_right_outlined, color: colors.primaryColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
