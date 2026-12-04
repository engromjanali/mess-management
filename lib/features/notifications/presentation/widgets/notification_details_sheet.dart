import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart' show GestureBinding, PointerScrollEvent, PointerSignalEvent;
import 'package:full_screen_bottom_sheet/full_screen_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/features/notice/presentation/screens/notice_details_screen.dart';

/// Shows a notification's notice over the list: on phones a sheet that expands
/// into a full-screen page, on wider screens a dialog.
Future<void> showNotificationDetails(BuildContext context, String noticeId) {
  if (!ResponsiveHelper.isMobile(context)) {
    return showDialog<void>(context: context, builder: (_) => _NotificationDetailsDialog(noticeId: noticeId));
  }
  // Not FullScreenBottomSheet.show: that opens the framework's sheet, while the
  // app's widgets need a material_ui one around them.
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (_) => _NotificationDetailsSheet(noticeId: noticeId),
  );
}

TextStyle _titleStyle(BuildContext context) => AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: context.customThemeColors.textPrimaryColor);

/// The title and close button stay put while the notice scrolls under them.
class _NotificationDetailsDialog extends StatelessWidget {
  const _NotificationDetailsDialog({required this.noticeId});

  final String noticeId;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Dialog(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      insetPadding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusExtra2Large)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * 0.86),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeSmall, Dimensions.paddingSizeSmall),
              child: Row(children: [
                Expanded(child: Text(context.local.uiNotifications, maxLines: 1, overflow: TextOverflow.ellipsis, style: _titleStyle(context))),
                const CloseButton(),
              ]),
            ),
            Divider(height: 1, color: colors.dividerColor),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
                child: SelectionArea(child: NoticeDetailsScreen(noticeId: noticeId, embedded: true)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationDetailsSheet extends StatefulWidget {
  const _NotificationDetailsSheet({required this.noticeId});

  final String noticeId;

  @override
  State<_NotificationDetailsSheet> createState() => _NotificationDetailsSheetState();
}

class _NotificationDetailsSheetState extends State<_NotificationDetailsSheet> {
  static const double _initialExtent = 0.7;

  final _controller = DraggableScrollableController();
  bool _expanding = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// A mouse wheel or trackpad scroll doesn't resize the sheet by itself, so
  /// until it is full height the scroll expands it instead of moving the text.
  void _expandOnScroll(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy <= 0 || !_controller.isAttached || _controller.size > 0.999) return;
    // Registered from inside the scroll view, so this wins over its scrolling.
    GestureBinding.instance.pointerSignalResolver.register(event, (_) async {
      if (_expanding) return;
      _expanding = true;
      await _controller.animateTo(1, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      _expanding = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final background = Theme.of(context).scaffoldBackgroundColor;
    final view = MediaQueryData.fromView(View.of(context));
    // A mouse can drag the sheet up too, as in a narrow browser window.
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      child: FullScreenBottomSheet(
        controller: _controller,
        initialExtent: _initialExtent,
        minExtent: 0.4,
        snap: true,
        snapSizes: const [_initialExtent],
        backgroundColor: background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtra2Large)),
        // The package reads the framework's theme, so every color is passed in.
        headerBuilder: (context, metrics) => Listener(
          onPointerSignal: _expandOnScroll,
          child: FullScreenBottomSheetBar(
            metrics: metrics,
            title: Text(context.local.uiNotifications),
            titleStyle: _titleStyle(context),
            backgroundColor: background,
            border: Border(bottom: BorderSide(color: colors.dividerColor, width: 0.5)),
            dragHandle: Container(width: 40, height: 4, decoration: BoxDecoration(color: colors.dividerColor, borderRadius: BorderRadius.circular(2))),
            sheetTrailing: const CloseButton(),
            pageLeading: const BackButton(),
          ),
        ),
        // No SelectionArea here: its text selection would take mouse drags away
        // from the sheet. Opaque and screen tall, so empty space drags too.
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerSignal: _expandOnScroll,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: view.size.height - view.padding.top - kToolbarHeight),
            child: Padding(
              padding: EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge + view.padding.bottom),
              child: Align(alignment: Alignment.topCenter, child: NoticeDetailsScreen(noticeId: widget.noticeId, embedded: true)),
            ),
          ),
        ),
      ),
    );
  }
}
