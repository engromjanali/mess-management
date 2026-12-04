import 'package:mess_pilot/core/helpers/date_time_picker_helper.dart';
import 'package:mess_pilot/core/widgets/app_dialog.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/core/widgets/app_user_avatar.dart';
import 'package:mess_pilot/core/widgets/member_dropdown_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_title.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_admin_bloc.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_admin_event.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_admin_state.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_formatters.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/member_meal_form_sheet.dart';

/// Admin-only meal management section.
///
/// Lets a manager add, edit and delete meals for a specific member on a
/// specific date, with member and date filters over the full record list.
/// Provides its own [MealAdminBloc] so it is self-contained inside the screen.
class MealAdminPanel extends StatelessWidget {
  const MealAdminPanel({this.showViewAll = true, this.showHeading = true, super.key});

  final bool showViewAll;
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MealAdminBloc>(
      create: (_) => getIt<MealAdminBloc>()..add(const MealAdminEvent.load()),
      child: _MealAdminView(showViewAll: showViewAll, showHeading: showHeading),
    );
  }
}

class _MealAdminView extends StatelessWidget {
  const _MealAdminView({required this.showViewAll, required this.showHeading});

  final bool showViewAll;
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeading) SectionTitle(
          title: context.local.manageMeals,
          icon: Icons.manage_accounts_rounded,
          showViewAll: showViewAll,
          toolTipsLabel: context.local.uiSeeAllMembers,
          viewAllAction: showViewAll ? () => context.push(AppRoutes.mealList) : null,
        ),
        BlocConsumer<MealAdminBloc, MealAdminState>(
          // A failed edit/delete keeps the list and reports the reason here;
          // a failed first load shows the error card instead.
          listenWhen: (previous, current) => previous is MealAdminLoaded && current is MealAdminError,
          listener: (context, state) => state.whenOrNull(error: (message) => context.showErrorSnackBar(message)),
          builder: (context, state) {
            return state.when(
              initial: () => _loading(context),
              loading: () => _loading(context),
              error: (message) => _ErrorCard(message: message),
              loaded: (data, memberId, date, busy) => _ManageCard(data: data, selectedMemberId: memberId, selectedDate: date, busy: busy),
            );
          },
        ),
      ],
    );
  }

  Widget _loading(BuildContext context) {
    // Inside the tab's scroll body the constraints are unbounded, so give the
    // loader a viewport-based height to center it in the visible page area.
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      width: double.infinity,
      child: const Center(child: AppLoader()),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppErrorState(error: message, onRetry: () => context.read<MealAdminBloc>().add(const MealAdminEvent.load()));
  }
}

class _ManageCard extends StatelessWidget {
  const _ManageCard({required this.data, required this.selectedMemberId, required this.selectedDate, required this.busy});

  final MealAdminEntity data;
  final String? selectedMemberId;
  final DateTime? selectedDate;

  /// A refresh or edit/delete is running: show progress and block actions.
  final bool busy;

  Future<void> _edit(BuildContext context, MemberMealEntity entry) async {
    final result = await showMemberMealForm(context, members: data.members, existing: entry);
    if (result != null && context.mounted) {
      context.read<MealAdminBloc>().add(MealAdminEvent.update(memberId: result.memberId, date: result.date, breakfast: result.breakfast, lunch: result.lunch, dinner: result.dinner));
    }
  }

  Future<void> _confirmDelete(BuildContext context, MemberMealEntity entry) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.local.uiDeleteMeal,
      message: '${data.memberName(entry.memberId)} · '
          '${MealFormatters.dayLabel(entry.date)}\n'
          '${context.local.uiThisRemovesTheRecordedMealForThatDay}',
      confirmLabel: context.local.delete,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (confirmed && context.mounted) {
      context.read<MealAdminBloc>().add(MealAdminEvent.delete(memberId: entry.memberId, date: entry.date));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final entries = data.entries;
    final recordCount = Text(
      '${entries.length} '
      '${entries.length == 1 ? 'record' : 'records'}',
      style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimaryColor),
    );

    return _Card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Same height either way so the card doesn't jump.
          if (busy) const LinearProgressIndicator(minHeight: 2) else const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                recordCount,
                const SizedBox(height: Dimensions.paddingSizeDefault),
                _Filters(members: data.members, selectedMemberId: selectedMemberId, selectedDate: selectedDate),
              ],
            ),
          ),
          Divider(height: 1, color: colors.dividerColor.withValues(alpha: 0.3)),
          if (entries.isEmpty)
            _EmptyState(filtered: selectedMemberId != null || selectedDate != null)
          else
            _EntryList(
              // A new filter starts from the first batch again.
              key: ValueKey((selectedMemberId, selectedDate)),
              count: entries.length,
              itemBuilder: (context, i) => _EntryRow(
                entry: entries[i],
                memberName: data.memberName(entries[i].memberId),
                memberPhoto: data.memberPhoto(entries[i].memberId),
                showMember: selectedMemberId == null,
                onEdit: busy ? null : () => _edit(context, entries[i]),
                onDelete: busy ? null : () => _confirmDelete(context, entries[i]),
              ),
            ),
        ],
      ),
    );
  }
}

/// The records inside the card, [_batch] at a time with a "Load more" button, so a
/// long season doesn't build thousands of rows at once.
class _EntryList extends StatefulWidget {
  const _EntryList({required this.count, required this.itemBuilder, super.key});

  final int count;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<_EntryList> {
  static const int _batch = 50;
  int _visible = _batch;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.count && i < _visible; i++) ...[
          if (i > 0) Divider(height: 1, color: colors.dividerColor.withValues(alpha: 0.3)),
          widget.itemBuilder(context, i),
        ],
        if (widget.count > _visible) Padding(padding: const EdgeInsets.all(Dimensions.paddingSizeDefault), child: OutlinedButton(onPressed: () => setState(() => _visible += _batch), child: Text(context.local.summaryLoadMore))),
      ],
    );
  }
}

/// Member dropdown + date picker filter row, with clear affordances.
class _Filters extends StatelessWidget {
  const _Filters({required this.members, required this.selectedMemberId, required this.selectedDate});

  final List<MealMemberEntity> members;
  final String? selectedMemberId;
  final DateTime? selectedDate;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await AppDateTimePicker.pickDate(context, initial: selectedDate ?? now, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 1, now.month, now.day));
    if (picked != null && context.mounted) {
      context.read<MealAdminBloc>().add(MealAdminEvent.selectDate(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final bloc = context.read<MealAdminBloc>();

    return Row(
      children: [
        // Member filter.
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
            decoration: BoxDecoration(
              color: colors.backgroundColor,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              border: Border.all(color: colors.borderColor.withValues(alpha: 0.5)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: selectedMemberId,
                isExpanded: true,
                icon: Icon(Icons.expand_more_rounded, color: colors.textHintColor),
                hint: Text(
                  context.local.uiAllMembers,
                  style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textSecondaryColor),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    child: Text(
                      context.local.uiAllMembers,
                      style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor),
                    ),
                  ),
                  for (final m in members)
                    DropdownMenuItem<String?>(
                      value: m.id,
                      child: MemberDropdownItem(name: m.name, photoUrl: m.photoUrl, style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor)),
                    ),
                ],
                onChanged: (v) => bloc.add(MealAdminEvent.selectMember(v)),
              ),
            ),
          ),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        // Date filter.
        Expanded(
          child: InkWell(
            onTap: () => _pickDate(context),
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeDefault),
              decoration: BoxDecoration(
                color: colors.backgroundColor,
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                border: Border.all(color: colors.borderColor.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.event_rounded, size: Dimensions.iconSizeSmall, color: colors.primaryColor),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Expanded(
                    child: Text(
                      selectedDate == null ? context.local.uiAllDates : MealFormatters.dayLabel(selectedDate!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: selectedDate == null ? colors.textSecondaryColor : colors.textPrimaryColor),
                    ),
                  ),
                  if (selectedDate != null)
                    InkWell(
                      onTap: () => bloc.add(const MealAdminEvent.selectDate(null)),
                      child: Icon(Icons.close_rounded, size: Dimensions.iconSizeSmall, color: colors.textHintColor),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.memberName, required this.showMember, required this.onEdit, required this.onDelete, this.memberPhoto});

  final MemberMealEntity entry;
  final String memberName;
  final String? memberPhoto;
  final bool showMember;

  /// Null while another action runs, which disables the buttons.
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final isCompact = ResponsiveHelper.isMobile(context) || ResponsiveHelper.isSmallTab(context);
    final mealLabel = isCompact ? '${MealFormatters.count(entry.total)} M' : '${MealFormatters.count(entry.total)} meals';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeDefault),
      child: Row(
        children: [
          if (showMember) ...[
            AppUserAvatar(name: memberName, photoUrl: memberPhoto),
            const SizedBox(width: Dimensions.paddingSizeSmall),
          ],
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showMember)
                  Text(
                    memberName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor),
                  ),
                Text(
                  MealFormatters.dayLabel(entry.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.sfProRoundedMedium.copyWith(
                    fontSize: showMember ? Dimensions.fontSizeSmall : Dimensions.fontSizeDefault,
                    color: showMember ? colors.textSecondaryColor : colors.textPrimaryColor,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Mini(label: context.local.uiB, value: entry.breakfast, accent: colors.warningColor),
                  _Mini(label: context.local.uiL, value: entry.lunch, accent: colors.primaryColor),
                  _Mini(label: context.local.uiD, value: entry.dinner, accent: colors.infoColor),
                ],
              ),
            ),
          ),
          Text(
            mealLabel,
            style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor),
          ),
          // Edit / delete actions.
          if (isCompact)
            PopupMenuButton<_MealAction>(
              tooltip: context.local.options,
              enabled: onEdit != null,
              icon: Icon(Icons.more_vert_rounded, color: colors.textSecondaryColor),
              onSelected: (action) {
                switch (action) {
                  case _MealAction.edit:
                    onEdit?.call();
                  case _MealAction.delete:
                    onDelete?.call();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _MealAction.edit,
                  child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.edit_rounded, color: context.customThemeColors.infoColor), title: Text(context.local.edit)),
                ),
                PopupMenuItem(
                  value: _MealAction.delete,
                  child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.delete_outline_rounded, color: context.customThemeColors.errorColor), title: Text(context.local.delete)),
                ),
              ],
            )
          else ...[
            const SizedBox(width: Dimensions.paddingSizeDefault),
            IconButton(
              tooltip: context.local.edit,
              visualDensity: VisualDensity.compact,
              onPressed: onEdit,
              icon: Icon(Icons.edit_rounded, size: Dimensions.iconSizeDefault, color: onEdit == null ? colors.textHintColor : colors.infoColor),
            ),
            IconButton(
              tooltip: context.local.delete,
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline_rounded, size: Dimensions.iconSizeDefault, color: onDelete == null ? colors.textHintColor : colors.errorColor),
            ),
          ],
        ],
      ),
    );
  }
}

enum _MealAction { edit, delete }

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered});
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(title: filtered ? context.local.stateNoMatchingMeals : context.local.noMealsYet, icon: Icons.no_meals_rounded);
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value, required this.accent});
  final String label;
  final double value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final muted = value == 0;
    final colors = context.customThemeColors;
    final color = muted ? colors.textHintColor : accent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
      child: Tooltip(
        message: '$label · ${MealFormatters.count(value)}',
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: muted ? 0.06 : 0.14),
            shape: BoxShape.circle,
          ),
          child: Text(
            MealFormatters.count(value),
            style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: color),
          ),
        ),
      ),
    );
  }
}

/// Shared rounded card container matching the meal screen's surface style.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Container(
      padding: padding ?? const EdgeInsets.all(Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: colors.cardBackgroundColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
        border: Border.all(color: colors.borderColor.withValues(alpha: 0.4)),
      ),
      // Keeps the top progress bar inside the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
