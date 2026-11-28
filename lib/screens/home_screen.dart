import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/daily_habit_item.dart';
import '../models/habit_model.dart';
import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/adatan_app_bar.dart';
import '../widgets/add_edit_habit_sheet.dart';
import '../widgets/date_navigator_bar.dart';
import '../widgets/empty_habits_state.dart';
import '../widgets/habit_actions_sheet.dart';
import '../widgets/habit_ledger.dart';
import '../widgets/hero_milestone_card.dart';
import '../widgets/milestone_edit_sheet.dart';
import '../widgets/note_bottom_sheet.dart';
import '../widgets/recovery_switch.dart';
import '../widgets/template_picker_sheet.dart';

/// Today command center: date navigator, milestone/progress hero, block ledger.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(dayViewProvider);
    final hasHabits = ref.watch(hasAnyHabitsProvider);
    final selectedDay = ref.read(selectedDayProvider.notifier);
    final actions = ref.read(habitActionsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AdatanAppBar(
        section: 'Today',
        trailing: RecoverySwitch(
          value: view.recoveryActive,
          onChanged: (value) => actions.setRecovery(view.day, value),
        ),
        bottom: DateNavigatorBar(
          day: view.day,
          today: view.today,
          onPrevious: () => selectedDay.shift(-1),
          onNext: view.isPast ? () => selectedDay.shift(1) : null,
          onToday: selectedDay.selectToday,
        ),
      ),
      floatingActionButton: view.isFuture
          ? null
          : AddHabitFab(onPressed: () => _addHabit(context, ref)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.margin,
            AppTheme.spaceMd,
            AppTheme.margin,
            AppTheme.spaceXl * 3,
          ),
          children: <Widget>[
            if (view.isPast)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                child: PastDayBanner(
                  day: view.day,
                  onBackToToday: selectedDay.selectToday,
                ),
              ),
            HeroMilestoneCard(
              snapshot: view.snapshot,
              milestoneTitle: view.milestoneTitle,
              milestoneDate: view.milestoneDate,
              showMilestone: view.showMilestone,
              onEditMilestone: () => _editMilestone(context, ref),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            if (!hasHabits)
              EmptyHabitsState(
                onCreateFirstHabit: () => _addHabit(context, ref),
                onLoadTemplate: () => _loadTemplate(context, ref),
              )
            else if (view.grouped.isEmpty)
              const NothingScheduled()
            else
              for (final entry in view.grouped.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spaceXl),
                  child: HabitBlockSection(
                    block: entry.key,
                    items: entry.value,
                    locked: view.isFuture,
                    onToggle: (item) => actions.toggleHabit(
                      item.habit.id,
                      view.day,
                    ),
                    onEditNote: (item) => _editNote(context, ref, item, view.day),
                    onLongPress: (item) => _openActions(context, ref, item),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- handlers
  Future<void> _editMilestone(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final draft = await showMilestoneEditSheet(
      context,
      title: settings.milestoneTitle,
      date: settings.milestoneDate,
      show: settings.showMilestone,
    );
    if (draft == null || !context.mounted) return;
    final notifier = ref.read(settingsProvider.notifier);
    notifier.setMilestoneTitle(draft.title);
    notifier.setMilestoneDate(draft.date);
    notifier.setShowMilestone(draft.show);
  }

  Future<void> _addHabit(BuildContext context, WidgetRef ref) async {
    final draft = await showAddEditHabitSheet(context);
    if (draft == null || !context.mounted) return;
    ref.read(habitActionsProvider).addHabit(draft);
    _say(context, 'Habit "${draft.title}" ditambahkan.');
  }

  Future<void> _loadTemplate(BuildContext context, WidgetRef ref) async {
    final pack = await showTemplatePickerSheet(context);
    if (pack == null || !context.mounted) return;
    final inserted = ref
        .read(habitActionsProvider)
        .applyTemplatePack(pack.habits);
    _say(context, '${inserted.length} habit dari "${pack.title}" dimuat.');
  }

  Future<void> _editNote(
    BuildContext context,
    WidgetRef ref,
    DailyHabitItem item,
    DateTime day,
  ) async {
    final result = await showNoteBottomSheet(
      context,
      habitTitle: item.title,
      day: day,
      initialNote: item.note,
    );
    if (result == null) return;
    ref.read(habitActionsProvider).saveNote(item.habit.id, result, day);
  }

  Future<void> _openActions(
    BuildContext context,
    WidgetRef ref,
    DailyHabitItem item,
  ) async {
    final habit = item.habit;
    final action = await showHabitActionsSheet(
      context,
      habit: habit,
      locked: ref.read(dayViewProvider).isFuture,
    );
    if (action == null || !context.mounted) return;
    final actions = ref.read(habitActionsProvider);
    switch (action) {
      case HabitAction.edit:
        final draft = await showAddEditHabitSheet(context, habit: habit);
        if (draft == null) return;
        actions.updateHabit(draft.applyTo(habit));
      case HabitAction.delete:
        if (await _confirmDelete(context, habit)) {
          actions.deleteHabit(habit.id);
        }
    }
  }

  Future<bool> _confirmDelete(BuildContext context, HabitModel habit) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerLowest,
        shape: const RoundedRectangleBorder(
          borderRadius: AppTheme.cardBorderRadius,
        ),
        title: const Text('Hapus habit?'),
        content: Text(
          '"${habit.title}" beserta seluruh catatan riwayatnya akan dihapus. '
          'Untuk sekadar berhenti sementara, jeda habit dari Kelola Daftar '
          'Habit di Settings.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.error,
              minimumSize: const Size(0, AppTheme.touchTarget),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _say(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
