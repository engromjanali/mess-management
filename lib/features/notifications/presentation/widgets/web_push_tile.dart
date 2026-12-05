import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/notifications/season_notification_service.dart';

/// Turns browser notifications on. Shows nothing outside the web app, or while
/// web push isn't set up.
class WebPushTile extends StatefulWidget {
  const WebPushTile({required this.service, super.key});

  final SeasonNotificationService service;

  @override
  State<WebPushTile> createState() => _WebPushTileState();
}

class _WebPushTileState extends State<WebPushTile> {
  WebPushStatus _status = WebPushStatus.unavailable;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    _run(widget.service.webPushStatus);
  }

  Future<void> _run(Future<WebPushStatus> Function() action) async {
    try {
      final status = await action();
      if (mounted) setState(() => _status = status);
    } on WebPushRegistrationException catch (error) {
      if (mounted) context.showErrorSnackBar(context.local.notificationWebFailed(error.reason.isEmpty ? '-' : error.reason));
    } catch (error) {
      if (mounted) context.showErrorSnackBar(error);
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  void _enable() {
    setState(() => _asking = true);
    // Nothing is awaited before the request, so it still counts as the click.
    _run(widget.service.enableWebPush);
  }

  @override
  Widget build(BuildContext context) {
    if (_status == WebPushStatus.unavailable) return const SizedBox.shrink();
    final colors = context.customThemeColors;
    final description = switch (_status) {
      WebPushStatus.on => context.local.notificationWebOn,
      WebPushStatus.blocked => context.local.notificationWebBlocked,
      WebPushStatus.unsupported => context.local.notificationWebUnsupported,
      _ => context.local.notificationWebOff,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeLarge),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.local.notificationWebTitle, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor)),
            Text(description, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor)),
          ]),
        ),
        if (_status == WebPushStatus.off) ...[
          const SizedBox(width: Dimensions.paddingSizeSmall),
          FilledButton(onPressed: _asking ? null : _enable, child: Text(context.local.notificationWebEnable)),
        ],
      ]),
    );
  }
}
