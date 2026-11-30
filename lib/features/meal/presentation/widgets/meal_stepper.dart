import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// A compact, accessible +/- stepper for a single meal count.
///
/// Steps in 0.5 increments from [min]; the decrement button disables at the
/// lower bound. Pass [max] to cap the value, otherwise it is unlimited.
/// The [accent] colours the value chip so it reads against the row.
class MealStepper extends StatelessWidget {
  const MealStepper({required this.value, required this.onChanged, required this.accent, this.step = 0.5, this.min = 0, this.max, super.key});

  final double value;
  final ValueChanged<double> onChanged;
  final Color accent;
  final double step;
  final double min;
  final double? max;

  String get _label => value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

  double _bounded(double next) => next.clamp(min, max ?? double.infinity).toDouble();

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final canDecrement = value > min;
    final canIncrement = max == null || value < max!;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundButton(icon: Icons.remove_rounded, enabled: canDecrement, accent: accent, onTap: () => onChanged(_bounded(value - step))),
        Container(
          constraints: const BoxConstraints(minWidth: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
          child: Text(
            _label,
            style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: colors.textPrimaryColor),
          ),
        ),
        _RoundButton(icon: Icons.add_rounded, enabled: canIncrement, accent: accent, onTap: () => onChanged(_bounded(value + step))),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.enabled, required this.accent, required this.onTap});

  final IconData icon;
  final bool enabled;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final fg = enabled ? accent : colors.textHintColor;

    return Material(
      color: enabled ? accent.withValues(alpha: 0.12) : colors.borderColor.withValues(alpha: 0.4),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Icon(icon, size: Dimensions.iconSizeDefault, color: fg),
        ),
      ),
    );
  }
}
