import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';

/// Page content width shared with the home screen and the desktop top bar: the
/// web width limit with [sidePadding] taken from inside it.
class PageLayout {
  const PageLayout._();

  /// Widest the content itself gets, for layouts that pad outside their width limit.
  static const double contentMaxWidth = Dimensions.webMaxWidth - Dimensions.paddingSizeExtraLarge24 * 2;

  /// The space left and right of a sliver in a scroll view [width] wide, which
  /// keeps it in the same centered column as box content.
  static double sliverSide(BuildContext context, double width) => math.max(0.0, (width - Dimensions.webMaxWidth) / 2) + sidePadding(context);

  /// Space left and right of the page content.
  static double sidePadding(BuildContext context) => ResponsiveHelper.isDesktop(context) || ResponsiveHelper.isBigTab(context) ? Dimensions.paddingSizeExtraLarge24 : Dimensions.paddingSizeLarge;
}
