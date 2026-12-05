import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/notifications/season_notification_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Says whether notifications are allowed and offers the next step. Shows
/// nothing where there are no pushes.
class PushPermissionTile extends StatefulWidget {
  const PushPermissionTile({required this.service, this.padding = const EdgeInsets.only(bottom: Dimensions.paddingSizeLarge), super.key});

  final SeasonNotificationService service;
  final EdgeInsetsGeometry padding;

  @override
  State<PushPermissionTile> createState() => _PushPermissionTileState();
}

class _PushPermissionTileState extends State<PushPermissionTile> {
  PushStatus _status = PushStatus.unavailable;
  bool _asking = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The permission may change outside the app, or when the request made on load is answered.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    widget.service.permissionChanges.addListener(_refresh);
    _refresh();
  }

  @override
  void dispose() {
    widget.service.permissionChanges.removeListener(_refresh);
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() => _run(widget.service.pushStatus);

  Future<void> _run(Future<PushStatus> Function() action) async {
    try {
      final status = await action();
      if (mounted) setState(() => _status = status);
    } on PushRegistrationException catch (error) {
      if (mounted) {
        final reason = error.reason.isEmpty ? '-' : error.reason;
        context.showErrorSnackBar(widget.service.isWeb ? context.local.notificationWebFailed(reason) : context.local.notificationDeviceFailed(reason));
      }
    } catch (error) {
      if (mounted) context.showErrorSnackBar(error);
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  Future<void> _enable() async {
    setState(() => _asking = true);
    // Nothing is awaited before the request, so it still counts as the click.
    await _run(widget.service.enablePush);
    // A phone that no longer shows the request can only be changed in its settings.
    if (mounted && !widget.service.isWeb && _status == PushStatus.blocked) await _openDeviceSettings();
  }

  Future<void> _openDeviceSettings() async {
    if (defaultTargetPlatform == TargetPlatform.iOS && await launchUrl(Uri.parse('app-settings:'))) return;
    if (mounted) _showSteps(context.local.notificationDeviceSteps);
  }

  void _showSteps(String steps) => context.showCustomDialog<void>(
    child: Builder(
      builder: (dialog) => AlertDialog(
        title: Text(dialog.local.notificationHowToAllow),
        content: Text(steps),
        actions: [TextButton(onPressed: () => Navigator.of(dialog).pop(), child: Text(dialog.local.close))],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_status == PushStatus.unavailable) return const SizedBox.shrink();
    final colors = context.customThemeColors;
    final web = widget.service.isWeb;
    final description = switch (_status) {
      PushStatus.on => web ? context.local.notificationWebOn : context.local.notificationDeviceOn,
      PushStatus.blocked => web ? context.local.notificationWebBlocked : context.local.notificationDeviceBlocked,
      PushStatus.unsupported => context.local.notificationWebUnsupported,
      _ => web ? context.local.notificationWebOff : context.local.notificationDeviceOff,
    };
    // A blocked browser can't be asked again, so it gets the steps instead.
    final button = switch (_status) {
      PushStatus.off => (context.local.notificationWebEnable, _enable),
      PushStatus.blocked when web => (context.local.notificationHowToAllow, () => _showSteps(context.local.notificationWebSteps)),
      PushStatus.blocked => (context.local.notificationWebEnable, _enable),
      _ => null,
    };
    return Padding(
      padding: widget.padding,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Dimensions.paddingSizeSmall,
        runSpacing: Dimensions.paddingSizeSmall,
        children: [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(web ? context.local.notificationWebTitle : context.local.notificationDeviceTitle, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor)),
            Text(description, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor)),
          ]),
          if (button case (final label, final onPressed)) FilledButton(onPressed: _asking ? null : onPressed, child: Text(label)),
        ],
      ),
    );
  }
}
