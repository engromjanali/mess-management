import 'package:mess_pilot/core/notifications/season_notification_service.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/push_permission_tile.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/usecase/usecase.dart';
import 'package:mess_pilot/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/errors/user_error_message.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/core/widgets/app_switch.dart';

/// Chooses which kinds of notification are pushed: a sheet on phones, a dialog
/// on wider screens.
Future<void> showNotificationSettings(BuildContext context) => context.showAdaptiveSheet<void>(child: const _NotificationSettings());

class _NotificationSettings extends StatefulWidget {
  const _NotificationSettings();

  @override
  State<_NotificationSettings> createState() => _NotificationSettingsState();
}

class _NotificationSettingsState extends State<_NotificationSettings> {
  Map<String, bool>? _settings;
  Object? _failure;
  final Set<String> _saving = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failure = null);
    final result = await getIt<GetPushSettingsUseCase>()(const NoParams());
    if (!mounted) return;
    result.when(success: (success) => setState(() => _settings = success.data), failure: (failure) => setState(() => _failure = failure.error));
  }

  Future<void> _set(String category, bool enabled) async {
    setState(() {
      _saving.add(category);
      _settings = {..._settings!, category: enabled};
    });
    final result = await getIt<SetPushSettingUseCase>()(SetPushSettingParams(category: category, enabled: enabled));
    if (!mounted) return;
    result.when(
      // Only this switch: another one may still be on its way.
      success: (success) => setState(() => _settings = {..._settings!, category: success.data[category] ?? enabled}),
      failure: (failure) {
        setState(() => _settings = {..._settings!, category: !enabled});
        context.showErrorSnackBar(failure.error);
      },
    );
    setState(() => _saving.remove(category));
  }

  /// The name of a category, null for one this app version doesn't know.
  String? _name(String category) => switch (category) {
    'notice' => context.local.notificationCategoryNotice,
    'meal' => context.local.notificationCategoryMeal,
    'money' => context.local.notificationCategoryMoney,
    'poll' => context.local.notificationCategoryPoll,
    'season' => context.local.notificationCategorySeason,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final settings = _settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(child: Text(context.local.notificationSettings, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: colors.textPrimaryColor))),
          const CloseButton(),
        ]),
        const SizedBox(height: Dimensions.paddingSizeSmall),
        if (SeasonNotificationService.instance case final service?) PushPermissionTile(service: service),
        Text(context.local.notificationSettingsHint, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor)),
        const SizedBox(height: Dimensions.paddingSizeLarge),
        if (_failure != null) ...[
          Text(userErrorMessage(_failure!, context.local), textAlign: TextAlign.center),
          TextButton(onPressed: _load, child: Text(context.local.tryAgain)),
        ] else if (settings == null)
          const Padding(padding: EdgeInsets.all(Dimensions.paddingSizeLarge), child: Center(child: AppLoader()))
        else
          for (final entry in settings.entries)
            if (_name(entry.key) case final String name)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
                child: AppSwitch(
                  title: Text(name, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor)),
                  value: entry.value,
                  onChanged: _saving.contains(entry.key) ? null : (value) => _set(entry.key, value),
                ),
              ),
      ],
    );
  }
}
