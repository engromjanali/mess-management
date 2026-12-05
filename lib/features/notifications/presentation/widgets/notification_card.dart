import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/custom_theme_colors.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/features/notifications/domain/entities/notification_entity.dart';
import 'package:mess_pilot/features/notifications/presentation/widgets/notification_kind.dart';

/// One entry of the notification inbox.
class NotificationCard extends StatelessWidget {
  const NotificationCard({required this.notification, this.opening = false, this.onTap, super.key});

  final AppNotification notification;

  /// Whether its destination is being looked up.
  final bool opening;

  /// Null while another entry is being opened.
  final VoidCallback? onTap;

  static final _dateFormat = DateFormat('dd MMM yyyy, hh:mm a', 'en');

  @override
  Widget build(BuildContext context) {
    final item = notification;
    final colors = context.colorScheme;
    final kind = notificationKind(item.type);
    final tint = context.theme.extension<CustomThemeColors>()?.statusColor(kind.status) ?? colors.primary;
    return Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            color: colors.surfaceContainerLow,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: item.read ? colors.outlineVariant.withValues(alpha: 0.45) : colors.primary)),
            child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(18), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(backgroundColor: tint.withValues(alpha: 0.12), foregroundColor: tint, child: opening ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(kind.icon)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text(kind.titleOf(context, item), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textTheme.titleMedium?.copyWith(fontWeight: item.read ? FontWeight.w500 : FontWeight.bold))),
                ]),
                const SizedBox(height: 6),
                Text(kind.bodyOf(context, item), maxLines: 2, overflow: TextOverflow.ellipsis, style: context.textTheme.bodyMedium),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Wrap(alignment: WrapAlignment.end, spacing: 12, runSpacing: 6, children: [
                    if (item.seasonName != null) Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.event_repeat_rounded, size: 14, color: colors.primary),
                      const SizedBox(width: 4),
                      Flexible(child: Text(item.seasonName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textTheme.labelMedium?.copyWith(color: colors.primary))),
                    ]),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.schedule_rounded, size: 14, color: colors.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Flexible(child: Text(_dateFormat.format(item.createdAt.toLocal()), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textTheme.labelSmall)),
                    ]),
                  ]),
                ),
              ])),
            ]))),
          );
  }
}
