import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';

/// One tab of a [SegmentedTabBar].
class PillTab<T> {
  const PillTab({required this.value, required this.label});

  final T value;
  final String label;
}

/// The app's one tab menu: equal-width segments with a sliding selection. When
/// the tabs don't fit it scrolls sideways, and the selected tab is always
/// brought to the middle, whether it was tapped or set by the screen.
class SegmentedTabBar<T> extends StatefulWidget {
  const SegmentedTabBar({required this.tabs, required this.selected, required this.onChanged, super.key}) : assert(tabs.length >= 2);

  final List<PillTab<T>> tabs;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  State<SegmentedTabBar<T>> createState() => _SegmentedTabBarState<T>();
}

class _SegmentedTabBarState<T> extends State<SegmentedTabBar<T>> {
  int? _pressedIndex;
  final _scroll = ScrollController();
  int? _focusedIndex;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Scrolls the tab at [index] to the middle of the [viewport], once built.
  void _focus(int index, double viewport, double segmentWidth, double spacing, double outerPadding) {
    if (_focusedIndex == index) return;
    _focusedIndex = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final middle = outerPadding + (segmentWidth + spacing) * index + segmentWidth / 2;
      final target = (middle - viewport / 2).clamp(0.0, _scroll.position.maxScrollExtent);
      _scroll.animateTo(target, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final selectedIndex = widget.tabs.indexWhere((tab) => tab.value == widget.selected);
    const outerPadding = 6.0;
    const tabSpacing = Dimensions.paddingSizeSmall;
    const duration = Duration(milliseconds: 320);
    const curve = Curves.easeOutCubic;
    final height = math.max(Dimensions.buttonHeight, MediaQuery.textScalerOf(context).scale(Dimensions.fontSizeDefault) * 1.4 + outerPadding * 2);
    final borderRadius = BorderRadius.circular(Dimensions.radiusLarge);
    var labelWidth = 0.0;
    for (final tab in widget.tabs) {
      final painter = TextPainter(
        text: TextSpan(text: tab.label, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      labelWidth = math.max(labelWidth, painter.width);
      painter.dispose();
    }

    final contentWidth = (labelWidth + Dimensions.paddingSizeSmall * 2).ceilToDouble() * widget.tabs.length + outerPadding * 2 + tabSpacing * (widget.tabs.length - 1);

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final needsScroll = contentWidth > constraints.maxWidth;
          if (needsScroll && selectedIndex >= 0) {
            final segmentWidth = (contentWidth - outerPadding * 2 - tabSpacing * (widget.tabs.length - 1)) / widget.tabs.length;
            _focus(selectedIndex, constraints.maxWidth, segmentWidth, tabSpacing, outerPadding);
          }
          final content = Container(
            width: contentWidth,
            height: height,
            decoration: BoxDecoration(
              color: context.theme.cardColor,
              borderRadius: borderRadius,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final segmentWidth = math.max(0.0, constraints.maxWidth - outerPadding * 2 - tabSpacing * (widget.tabs.length - 1)) / widget.tabs.length;
          return Stack(
            children: [
              if (selectedIndex >= 0)
                AnimatedPositionedDirectional(
                  duration: duration,
                  curve: curve,
                  start: outerPadding + (segmentWidth + tabSpacing) * selectedIndex,
                  top: outerPadding,
                  width: segmentWidth,
                  height: height - outerPadding * 2,
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.primaryColor,
                      borderRadius: borderRadius,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(outerPadding),
                child: Row(
                  spacing: tabSpacing,
                  children: [
                    for (var index = 0; index < widget.tabs.length; index++)
                      Expanded(
                        child: Semantics(
                          selected: index == selectedIndex,
                          button: true,
                          child: Material(
                            color: index == selectedIndex ? Colors.transparent : colors.primaryColor.withValues(alpha: 0.15),
                            borderRadius: borderRadius,
                            child: InkWell(
                              borderRadius: borderRadius,
                              onHighlightChanged: (pressed) => setState(() => _pressedIndex = pressed ? index : null),
                              onTap: () { if (index != selectedIndex) widget.onChanged(widget.tabs[index].value); },
                              child: AnimatedScale(
                                scale: _pressedIndex == index ? 0.96 : 1,
                                duration: const Duration(milliseconds: 120),
                                curve: Curves.easeOut,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                                    child: AnimatedDefaultTextStyle(
                                      duration: duration,
                                      curve: curve,
                                      style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: index == selectedIndex ? context.theme.colorScheme.onPrimary : colors.primaryColor),
                                      child: Text(widget.tabs[index].label, maxLines: 1, overflow: TextOverflow.ellipsis),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      );
          if (needsScroll) {
            return SingleChildScrollView(controller: _scroll, scrollDirection: Axis.horizontal, child: content);
          }
          return content;
        },
      ),
    );
  }
}
