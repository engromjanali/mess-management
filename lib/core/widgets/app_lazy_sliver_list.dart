import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';

/// A long list of cards inside a `CustomScrollView`, in the page column.
///
/// Only the rows near the screen are built. It also opens [batch] items at a time,
/// adding more as the end comes near, so dragging the scrollbar can never jump over
/// thousands of rows that would all have to be laid out in one frame.
class AppLazySliverList extends StatefulWidget {
  const AppLazySliverList({required this.width, required this.itemCount, required this.itemBuilder, this.twoColumns = false, this.top = 0, this.bottom = 0, super.key});

  static const int batch = 50;

  /// Content this wide shows two independent columns, when [twoColumns] allows it.
  static const double twoColumnWidth = 720;

  /// How close to the last opened item the build gets before more are opened.
  static const int _lookAhead = 10;

  /// Width of the scroll view. Take it from a `LayoutBuilder` around the scroll view:
  /// a `SliverLayoutBuilder` would rebuild every visible row on each scrolled frame.
  final double width;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final bool twoColumns;
  final double top;
  final double bottom;

  @override
  State<AppLazySliverList> createState() => _AppLazySliverListState();
}

class _AppLazySliverListState extends State<AppLazySliverList> {
  int _opened = AppLazySliverList.batch;
  bool _opening = false;

  void _openMore() {
    if (_opening) return;
    _opening = true;
    // Called while laying out, so the new rows are added after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _opening = false;
      if (mounted) setState(() => _opened += AppLazySliverList.batch);
    });
  }

  @override
  Widget build(BuildContext context) {
    final side = PageLayout.sliverSide(context, widget.width);
    final columns = widget.twoColumns && widget.width - side * 2 >= AppLazySliverList.twoColumnWidth ? 2 : 1;
    final shown = math.min(_opened, widget.itemCount);

    Widget column(int offset) => SliverList.builder(
      itemCount: (shown - offset + columns - 1) ~/ columns,
      itemBuilder: (context, row) {
        final index = row * columns + offset;
        if (shown < widget.itemCount && index >= shown - AppLazySliverList._lookAhead) _openMore();
        return Padding(padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault), child: widget.itemBuilder(context, index));
      },
    );

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(side, widget.top, side, widget.bottom),
      sliver: columns == 1
          ? column(0)
          : SliverCrossAxisGroup(
              slivers: [
                SliverCrossAxisExpanded(flex: 1, sliver: SliverPadding(padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeDefault / 2), sliver: column(0))),
                SliverCrossAxisExpanded(flex: 1, sliver: SliverPadding(padding: const EdgeInsetsDirectional.only(start: Dimensions.paddingSizeDefault / 2), sliver: column(1))),
              ],
            ),
    );
  }
}
