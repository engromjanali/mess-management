import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// One compact record line: a date/title on the left, an amount or count on the right.
class SummaryRecordRow extends StatelessWidget {
  const SummaryRecordRow({required this.title, required this.trailing, this.subtitle, this.trailingColor, super.key});

  final String title;
  final String? subtitle;
  final String trailing;
  final Color? trailingColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.dividerColor))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 14, color: colors.textPrimaryColor)),
                if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: 12, color: colors.textSecondaryColor)),
              ],
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeDefault),
          Text(trailing, maxLines: 1, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: 14, color: trailingColor ?? colors.textPrimaryColor)),
        ],
      ),
    );
  }
}
