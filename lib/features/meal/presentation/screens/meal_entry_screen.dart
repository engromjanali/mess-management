import 'package:mess_pilot/core/helpers/date_time_picker_helper.dart';
import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/core/helpers/page_layout.dart';
import 'package:mess_pilot/core/widgets/app_page_scroll_view.dart';
import 'package:mess_pilot/features/home/presentation/widgets/main_page_body.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/core/widgets/app_user_avatar.dart';
import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/extensions/screen_matres_extensions.dart';
import 'package:mess_pilot/core/helpers/responsive_helper.dart';
import 'package:mess_pilot/features/home/presentation/widgets/animated_entrance.dart';
import 'package:mess_pilot/features/home/presentation/widgets/section_title.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_member_entity.dart';
import 'package:mess_pilot/features/meal/domain/entities/meal_request_entity.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_admin_bloc.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_admin_event.dart';
import 'package:mess_pilot/features/meal/presentation/bloc/meal_admin_state.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/apply_to_all_card.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/meal_formatters.dart';
import 'package:mess_pilot/features/meal/presentation/widgets/member_meal_form_sheet.dart';

/// Admin page to add meals for a chosen day: one B/L/D for every member at
/// once, adjusted per member before saving. Regular add mode is add-only;
/// request-review mode preloads member requests and updates that day's entries.
/// Responsive across phone / tablet / desktop.
class MealEntryScreen extends StatelessWidget {
  const MealEntryScreen({super.key, this.embedded = false, this.initialDate, this.requestPrefill});

  final bool embedded;
  final DateTime? initialDate;
  final MealRequestApplyDraft? requestPrefill;

  @override
  Widget build(BuildContext context) {
    // The screen edits one day at a time, so only that day's records are loaded.
    final date = _MealEntryViewState.dayOf(requestPrefill?.date ?? initialDate ?? DateTime.now());
    return BlocProvider<MealAdminBloc>(create: (_) => getIt<MealAdminBloc>()..add(MealAdminEvent.load(date: date)), child: _MealEntryView(embedded: embedded, initialDate: initialDate, requestPrefill: requestPrefill));
  }
}

class _MealEntryView extends StatefulWidget {
  const _MealEntryView({this.embedded = false, this.initialDate, this.requestPrefill});

  final bool embedded;
  final DateTime? initialDate;
  final MealRequestApplyDraft? requestPrefill;

  @override
  State<_MealEntryView> createState() => _MealEntryViewState();
}

class _MealEntryViewState extends State<_MealEntryView> {
  late DateTime _date;
  MealMutationEntity? _lastMutation;

  static DateTime dayOf(DateTime value) => DateTime(value.year, value.month, value.day);

  static DateTime _today() => dayOf(DateTime.now());

  @override
  void initState() {
    super.initState();
    _date = dayOf(widget.requestPrefill?.date ?? widget.initialDate ?? _today());
  }

  Future<void> _pickDate() async {
    final picked = await AppDateTimePicker.pickDate(context, initial: _date, firstDate: DateTime(_date.year - 1), lastDate: DateTime(_date.year + 1, _date.month, _date.day));
    if (picked != null && mounted) {
      setState(() => _date = dayOf(picked));
      // Load that day's records from the server.
      context.read<MealAdminBloc>().add(MealAdminEvent.selectDate(_date));
    }
  }

  @override
  Widget build(BuildContext context) {
    final showWebAppBar = MainPageBody.showWebAppBar(context);
    final body = BlocConsumer<MealAdminBloc, MealAdminState>(
      listener: (context, state) {
        state.maybeWhen(
          loaded: (data, _, _, _) {
            final mutation = data.mutation;
            if (mutation != null && !identical(_lastMutation, mutation)) {
              _lastMutation = mutation;
              context.showSuccessSnackBar(mutation.action == 'apply_requests' ? context.local.mealRequestApplied : context.local.mealAddedForMembers(mutation.createdCount));
              if (widget.embedded) {
                context.go(AppRoutes.mealsManage);
              } else if (context.canPop()) {
                context.pop(mutation.action == 'apply_requests');
              }
            }
          },
          error: (message) => context.showErrorSnackBar(message),
          orElse: () {},
        );
      },
      builder: (context, state) {
        return state.maybeWhen(
          loading: () => const Center(child: AppLoader()),
          error: (message) => _ErrorView(message: message, date: _date),
          loaded: (data, _, _, busy) => Stack(
            children: [
              _Body(data: data, date: _date, onPickDate: _pickDate, saving: busy, requestPrefill: widget.requestPrefill),
              if (busy) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
            ],
          ),
          orElse: () => const Center(child: AppLoader()),
        );
      },
    );

    if (widget.embedded) return body;

    return Scaffold(
      endDrawer: showWebAppBar ? const WebProfileDrawer() : null,
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: showWebAppBar ? null : AppBar(title: Text(context.local.addMeal)),
      body: MainPageBody(title: context.local.addMeal, child: body),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.date});
  final String message;

  /// The day the screen shows; the retry loads that day again.
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return AppErrorState(error: message, onRetry: () => context.read<MealAdminBloc>().add(MealAdminEvent.load(date: date)));
  }
}

class _Body extends StatefulWidget {
  const _Body({required this.data, required this.date, required this.onPickDate, required this.saving, this.requestPrefill});
  final MealAdminEntity data;
  final DateTime date;
  final VoidCallback onPickDate;
  final MealRequestApplyDraft? requestPrefill;

  /// The day's meals are being saved: the form is locked until it finishes.
  final bool saving;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  double _breakfast = 0;
  double _lunch = 1;
  double _dinner = 1;
  final Map<String, MemberMealEntity> _drafts = {};

  @override
  void initState() {
    super.initState();
    for (final meal in widget.requestPrefill?.meals ?? const <MemberMealEntity>[]) {
      _drafts[meal.memberId] = meal;
    }
  }

  @override
  void didUpdateWidget(covariant _Body oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date.year != widget.date.year || oldWidget.date.month != widget.date.month || oldWidget.date.day != widget.date.day) {
      // Keep the picked meals when only the day changes; move them to the new day.
      _drafts.updateAll((_, meal) => MemberMealEntity(memberId: meal.memberId, date: widget.date, breakfast: meal.breakfast, lunch: meal.lunch, dinner: meal.dinner));
    }
  }

  /// This member's record on [date], or null if none recorded.
  MemberMealEntity? _recordFor(String memberId) {
    for (final e in widget.data.entries) {
      if (e.memberId == memberId && e.sameDay(widget.date)) return e;
    }
    return null;
  }

  MemberMealEntity? _mealFor(String memberId) => _drafts[memberId] ?? _recordFor(memberId);

  /// Whether any member already has a meal on the selected day.
  bool get _dayHasMeals => widget.data.entries.any((e) => e.sameDay(widget.date));

  /// Save is enabled once at least one member has a non-zero draft.
  bool get _hasMealsToSave => _drafts.values.any((meal) => meal.total > 0);

  bool get _canSave => widget.requestPrefill == null ? _hasMealsToSave : _drafts.isNotEmpty;

  void _applyToAll(BuildContext context) {
    setState(() {
      for (final member in widget.data.activeMembers) {
        _drafts[member.id] = MemberMealEntity(memberId: member.id, date: widget.date, breakfast: _breakfast, lunch: _lunch, dinner: _dinner);
      }
    });
    context.showSuccessSnackBar(context.local.mealAppliedToAllMembers);
  }

  void _saveAll(BuildContext context) {
    final requestPrefill = widget.requestPrefill;
    if (requestPrefill != null) {
      context.read<MealAdminBloc>().add(MealAdminEvent.applyRequests(date: widget.date, requestIds: requestPrefill.requestIds, meals: _drafts.values.toList()));
      return;
    }

    if (_dayHasMeals) {
      context.showErrorSnackBar(context.local.mealsAlreadyAdded(MealFormatters.dayLabel(widget.date)));
      return;
    }

    context.read<MealAdminBloc>().add(MealAdminEvent.addForDay(date: widget.date, meals: _drafts.values.where((meal) => meal.total > 0).toList()));
  }

  Future<void> _edit(BuildContext context, MealMemberEntity member) async {
    final result = await showMemberMealForm(context, members: widget.data.activeMembers, existing: _mealFor(member.id), presetMemberId: member.id, presetDate: widget.date, mealOnlyEdit: true);
    if (result != null) {
      setState(() {
        _drafts[result.memberId] = MemberMealEntity(memberId: result.memberId, date: widget.date, breakfast: result.breakfast, lunch: result.lunch, dinner: result.dinner);
      });
    }
  }

  void _delete(BuildContext context, MealMemberEntity member) {
    setState(() {
      _drafts[member.id] = MemberMealEntity(memberId: member.id, date: widget.date);
    });
  }

  void _changeMeal(double breakfast, double lunch, double dinner) {
    setState(() {
      _breakfast = breakfast;
      _lunch = lunch;
      _dinner = dinner;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Members who left keep their history but can't get new meals.
    final members = widget.data.activeMembers;

    // While saving, taps are blocked so the day can't be changed or re-sent.
    return AbsorbPointer(
      absorbing: widget.saving,
      child: AppPageScrollView(
        child: Column(
          children: [
            Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: PageLayout.sidePadding(context), vertical: Dimensions.paddingSizeLarge),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;

                  final applyCard = AnimatedEntrance(
                    child: ApplyToAllCard(
                      memberCount: members.length,
                      breakfast: _breakfast,
                      lunch: _lunch,
                      dinner: _dinner,
                      dateLabel: MealFormatters.dayLabel(widget.date),
                      onChanged: _changeMeal,
                      onApplyToAll: () => _applyToAll(context),
                    ),
                  );

                  final membersColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(title: context.local.members, icon: Icons.people_alt_rounded),
                      for (var i = 0; i < members.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
                          child: AnimatedEntrance(
                            delay: Duration(milliseconds: 40 * i),
                            child: _MemberRow(
                              index: i + 1,
                              name: members[i].name,
                              photoUrl: members[i].photoUrl,
                              record: _mealFor(members[i].id),
                              mealRate: widget.data.mealRate,
                              onEdit: () => _edit(context, members[i]),
                              onDelete: () => _delete(context, members[i]),
                            ),
                          ),
                        ),
                    ],
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedEntrance(
                        child: _DateSelectorCard(date: widget.date, onTap: widget.requestPrefill == null ? widget.onPickDate : null),
                      ),
                      if (_dayHasMeals && widget.requestPrefill == null) ...[const SizedBox(height: Dimensions.paddingSizeDefault), _AlreadyAddedNotice(message: context.local.mealsAlreadyAdded(MealFormatters.dayLabel(widget.date)))],
                      const SizedBox(height: Dimensions.paddingSizeSmall),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SectionTitle(title: context.local.uiBulkSet, icon: Icons.edit_calendar_rounded),
                                  applyCard,
                                ],
                              ),
                            ),
                            const SizedBox(width: Dimensions.paddingSizeLarge),
                            Expanded(flex: 3, child: membersColumn),
                          ],
                        )
                      else ...[
                        SectionTitle(title: context.local.uiBulkSet, icon: Icons.edit_calendar_rounded),
                        applyCard,
                        const SizedBox(height: Dimensions.paddingSizeSmall),
                        membersColumn,
                      ],
                      const SizedBox(height: Dimensions.paddingSizeSmall),
                      _BottomSaveButton(saving: widget.saving, onSave: _canSave ? () => _saveAll(context) : null, label: widget.requestPrefill == null ? null : context.local.mealRequestApply),
                      SizedBox(height: context.bottomPadding),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
          ],
        ),
      ),
    );
  }
}

class _BottomSaveButton extends StatelessWidget {
  const _BottomSaveButton({required this.saving, required this.onSave, this.label});
  final bool saving;
  final VoidCallback? onSave;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final wide = ResponsiveHelper.isBigTab(context) || ResponsiveHelper.isDesktop(context);

    return Align(
      alignment: wide ? Alignment.centerRight : Alignment.center,
      child: SizedBox(
        width: wide ? 300 : double.infinity,
        height: Dimensions.buttonHeight,
        child: ElevatedButton.icon(
          onPressed: saving ? null : onSave,
          style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge))),
          icon: saving ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
           label: Text(label ?? context.local.save, style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
        ),
      ),
    );
  }
}

/// Inline error under the date card when the selected day already has meals.
class _AlreadyAddedNotice extends StatelessWidget {
  const _AlreadyAddedNotice({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: colors.errorColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        border: Border.all(color: colors.errorColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: colors.errorColor),
          const SizedBox(width: Dimensions.paddingSizeDefault),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.errorColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateSelectorCard extends StatelessWidget {
  const _DateSelectorCard({required this.date, required this.onTap});
  final DateTime date;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final now = DateTime.now();
    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 420;

        return Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
            child: Container(
              padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
                border: Border.all(color: colors.primaryColor.withValues(alpha: 0.25)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors.primaryColor.withValues(alpha: context.isDarkMode ? 0.20 : 0.10),
                    colors.infoColor.withValues(alpha: context.isDarkMode ? 0.14 : 0.06),
                  ],
                ),
              ),
              child: compact
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            _DateIcon(color: colors.primaryColor),
                            const SizedBox(width: Dimensions.paddingSizeDefault),
                            Expanded(
                              child: _DateText(isToday: isToday, date: date),
                            ),
                          ],
                        ),
                        const SizedBox(height: Dimensions.paddingSizeDefault),
                        if (onTap != null) FilledButton.icon(onPressed: onTap, icon: const Icon(Icons.edit_calendar_rounded, size: 18), label: Text(context.local.changeDate)),
                      ],
                    )
                  : Row(
                      children: [
                        _DateIcon(color: colors.primaryColor),
                        const SizedBox(width: Dimensions.paddingSizeDefault),
                        Expanded(
                          child: _DateText(isToday: isToday, date: date),
                        ),
                        const SizedBox(width: Dimensions.paddingSizeSmall),
                        if (onTap != null) FilledButton.icon(onPressed: onTap, icon: const Icon(Icons.edit_calendar_rounded, size: 18), label: Text(context.local.uiChange)),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _DateIcon extends StatelessWidget {
  const _DateIcon({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(Dimensions.radiusLarge)),
      child: Icon(Icons.calendar_month_rounded, color: color, size: Dimensions.iconSizeLarge),
    );
  }
}

class _DateText extends StatelessWidget {
  const _DateText({required this.isToday, required this.date});
  final bool isToday;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isToday ? context.local.uiTodayMealEntry : context.local.uiMealEntryDate,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: colors.textPrimaryColor),
        ),
        const SizedBox(height: 4),
        Text(
          MealFormatters.dayLabel(date),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textSecondaryColor),
        ),
      ],
    );
  }
}

/// One member's row for the selected day, with edit / delete actions.
class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.index, required this.name, required this.record, required this.mealRate, required this.onEdit, required this.onDelete, this.photoUrl});

  final int index;
  final String? photoUrl;
  final String name;
  final MemberMealEntity? record;
  final double mealRate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final total = record?.total ?? 0;
    final hasMeal = total > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;

        return Container(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            color: colors.cardBackgroundColor,
            borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
            border: Border.all(color: colors.borderColor.withValues(alpha: 0.4)),
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        AppUserAvatar(name: name, photoUrl: photoUrl),
                        const SizedBox(width: Dimensions.paddingSizeDefault),
                        Expanded(
                          child: _MemberMealText(name: name, total: total, hasMeal: hasMeal),
                        ),
                      ],
                    ),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    Wrap(
                      spacing: Dimensions.paddingSizeExtraSmall,
                      runSpacing: Dimensions.paddingSizeExtraSmall,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Wrap(
                          spacing: 2,
                          children: [
                            _Badge(label: context.local.uiB, value: record?.breakfast ?? 0, accent: colors.warningColor),
                            _Badge(label: context.local.uiL, value: record?.lunch ?? 0, accent: colors.primaryColor),
                            _Badge(label: context.local.uiD, value: record?.dinner ?? 0, accent: colors.infoColor),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: context.local.uiEditMember(name),
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.edit_rounded, size: Dimensions.iconSizeDefault, color: colors.infoColor),
                              onPressed: onEdit,
                            ),
                            IconButton(
                              tooltip: context.local.uiClearMember(name),
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.highlight_remove_sharp, size: Dimensions.iconSizeDefault, color: colors.errorColor),
                              onPressed: hasMeal ? onDelete : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    AppUserAvatar(name: name, photoUrl: photoUrl),
                    const SizedBox(width: Dimensions.paddingSizeDefault),
                    Expanded(
                      child: _MemberMealText(name: name, total: total, hasMeal: hasMeal),
                    ),
                    const SizedBox(width: Dimensions.paddingSizeSmall),
                    _Badge(label: context.local.uiB, value: record?.breakfast ?? 0, accent: colors.warningColor),
                    _Badge(label: context.local.uiL, value: record?.lunch ?? 0, accent: colors.primaryColor),
                    _Badge(label: context.local.uiD, value: record?.dinner ?? 0, accent: colors.infoColor),
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                    IconButton(
                      tooltip: context.local.uiEditMember(name),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.edit_rounded, size: Dimensions.iconSizeDefault, color: colors.infoColor),
                      onPressed: onEdit,
                    ),
                    IconButton(
                      tooltip: context.local.uiClearMember(name),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.highlight_remove_sharp, size: Dimensions.iconSizeDefault, color: colors.errorColor),
                      onPressed: hasMeal ? onDelete : null,
                    ),
                  ],
                ),
        );
      },
    );
  }
}


class _MemberMealText extends StatelessWidget {
  const _MemberMealText({required this.name, required this.total, required this.hasMeal});
  final String name;
  final double total;
  final bool hasMeal;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimaryColor),
        ),
        const SizedBox(height: 2),
        Text(
          hasMeal ? '${MealFormatters.count(total)} meals' : context.local.uiNoMealAdded,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: hasMeal ? colors.textSecondaryColor : colors.textHintColor),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.value, required this.accent});
  final String label;
  final double value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    final muted = value == 0;
    final color = muted ? colors.textHintColor : accent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Tooltip(
        message: '$label · ${MealFormatters.count(value)}',
        child: Container(
          width: 30,
          height: 30,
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
