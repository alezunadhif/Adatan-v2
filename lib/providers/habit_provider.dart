import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_helper.dart';
import '../core/formatting.dart';
import '../core/services/reminder_schedule.dart';
import '../models/daily_habit_item.dart';
import '../models/day_snapshot.dart';
import '../models/habit_model.dart';
import '../models/habit_draft.dart';
import '../models/readiness.dart';

/// The open database. Overridden at bootstrap (and in tests).
final repositoryProvider = Provider<DatabaseHelper>((ref) {
  throw StateError('repositoryProvider must be overridden at bootstrap');
});

/// Bumped after each successful write; derived providers watch it to rebuild.
final dataRevisionProvider = NotifierProvider<DataRevision, int>(
  DataRevision.new,
);

class DataRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Selected day (local midnight).
final selectedDayProvider = NotifierProvider<SelectedDay, DateTime>(
  SelectedDay.new,
);

class SelectedDay extends Notifier<DateTime> {
  @override
  DateTime build() => ref.watch(todayProvider);

  void select(DateTime day) => state = _clampToToday(day);

  void selectToday() => state = ref.read(todayProvider);

  void shift(int days) =>
      state = _clampToToday(state.add(Duration(days: days)));

  /// Future days are unreachable: the selection never moves past today,
  /// whichever entry point (arrows, heatmap, shell) asks for a day.
  DateTime _clampToToday(DateTime day) {
    final normalized = DateTime(day.year, day.month, day.day);
    final today = ref.read(todayProvider);
    return normalized.isAfter(today) ? today : normalized;
  }
}

/// Today's local midnight, taken from the database so the UI and the stored
/// data always agree on what "today" is (tests inject their own).
final todayProvider = Provider<DateTime>((ref) {
  final repo = ref.watch(repositoryProvider);
  final parsed = Fmt.parseIsoDate(repo.snapshot.todayKey);
  if (parsed != null) return parsed;
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Whether the database holds at least one habit.
///
/// Drives the Today empty state: a fresh install has ZERO habits and must never
/// see a fabricated checklist.
final hasAnyHabitsProvider = Provider<bool>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(repositoryProvider).snapshot.habits.isNotEmpty;
});

/// Everything the Today screen needs for the selected day.
class DayView {
  const DayView({
    required this.day,
    required this.today,
    required this.snapshot,
    required this.items,
    required this.grouped,
    required this.milestoneTitle,
    required this.milestoneDate,
    required this.showMilestone,
  });

  final DateTime day;
  final DateTime today;
  final DaySnapshot snapshot;

  /// Habits scheduled for [day], in ledger order.
  final List<DailyHabitItem> items;

  /// The same items grouped by time block.
  final Map<TimeBlock, List<DailyHabitItem>> grouped;

  final String? milestoneTitle;
  final DateTime? milestoneDate;
  final bool showMilestone;

  bool get isToday => day == today;
  bool get isPast => day.isBefore(today);
  bool get isFuture => day.isAfter(today);

  bool get recoveryActive => snapshot.recoveryActive;

  /// Days left to the milestone, or null when no target date is configured.
  int? get daysRemaining => milestoneDate == null
      ? null
      : Fmt.daysUntil(day, milestoneDate!);

  int get doneCount => snapshot.done;
  int get totalCount => snapshot.total;
  double get readiness => snapshot.readiness;
  ReadinessBand get band => snapshot.band;

  bool isDone(String habitId) =>
      items.any((item) => item.habit.id == habitId && item.done);

  String? noteFor(String habitId) {
    for (final item in items) {
      if (item.habit.id == habitId) return item.note;
    }
    return null;
  }
}

final dayViewProvider = Provider<DayView>((ref) {
  ref.watch(dataRevisionProvider);
  final repo = ref.watch(repositoryProvider);
  final day = ref.watch(selectedDayProvider);
  final today = ref.watch(todayProvider);
  final snapshot = repo.snapshot;

  final items = <DailyHabitItem>[];
  final grouped = <TimeBlock, List<DailyHabitItem>>{};
  for (final habit in repo.habitsFor(day)) {
    final item = DailyHabitItem(
      habit: habit,
      done: repo.isDone(habit.id, day),
      note: snapshot.noteFor(habit.id, day),
      recoveryActive: snapshot.recoveryDays.contains(Fmt.isoDate(day)),
    );
    items.add(item);
    grouped.putIfAbsent(habit.block, () => <DailyHabitItem>[]).add(item);
  }

  return DayView(
    day: day,
    today: today,
    snapshot: repo.snapshotFor(day),
    items: items,
    grouped: grouped,
    milestoneTitle: snapshot.milestoneTitle,
    milestoneDate: snapshot.milestoneDate,
    showMilestone: snapshot.showMilestone,
  );
});

/// Write-side facade over [DatabaseHelper].
///
/// Mutations are synchronous on the repository snapshot, then the data
/// revision is bumped so every derived provider recomputes exactly once.
class HabitActions {
  HabitActions(this._ref);

  final Ref _ref;

  DatabaseHelper get _repo => _ref.read(repositoryProvider);

  void _bump() => _ref.read(dataRevisionProvider.notifier).bump();

  /// Ticks or un-ticks [habitId] on [day].
  ///
  /// Works identically for today and any past date: applicability is the
  /// weekday, and no query filters by when the habit was created.
  void toggleHabit(String habitId, DateTime day) {
    _repo.toggleHabit(habitId, day);
    _bump();
  }

  void setDone(String habitId, bool done, DateTime day) {
    _repo.setHabitDone(habitId, done, day);
    _bump();
  }

  void saveNote(String habitId, String? note, DateTime day) {
    _repo.saveNote(habitId, note, day);
    _bump();
  }

  void setRecovery(DateTime day, bool active) {
    _repo.setRecovery(day, active);
    _bump();
  }

  void addHabit(HabitDraft draft) {
    _repo.addHabit(
      draft.toHabit(<String>{
        for (final habit in _repo.snapshot.habits) habit.id,
      }),
    );
    _bump();
  }

  void updateHabit(HabitModel habit) {
    _repo.updateHabit(habit);
    _bump();
  }

  void deleteHabit(String habitId) {
    _repo.deleteHabit(habitId);
    _bump();
  }

  void setReminder(String habitId, int? minuteOfDay) {
    _repo.setReminderMinute(habitId, minuteOfDay);
    _bump();
  }

  /// Pauses or resumes a habit; the history stays untouched.
  void setHabitActive(String habitId, bool active) {
    _repo.setHabitActive(habitId, active);
    _bump();
  }

  /// Seeds the database with a starter pack. Returns the habits inserted.
  List<HabitModel> applyTemplatePack(List<HabitModel> habits) {
    final inserted = _repo.insertTemplatePack(habits);
    _bump();
    return inserted;
  }

  void resetAll() {
    _repo.resetAll();
    _bump();
  }

  /// Selects [day]; navigation stays in the UI layer.
  void selectDay(DateTime day) =>
      _ref.read(selectedDayProvider.notifier).select(day);

  /// CSV export of one month (header + one row per day).
  String monthExport(DateTime anchor) {
    final buffer = StringBuffer()
      ..writeln('# Adatan — Riwayat ${Fmt.monthYear(anchor)}')
      ..writeln('Tanggal,Terjadwal,Selesai,Readiness,Recovery');
    for (final day in _repo.daysOfMonth(anchor)) {
      final snapshot = _repo.snapshotFor(day);
      buffer.writeln(
        '${Fmt.isoDate(day)},${snapshot.total},${snapshot.done},'
        '${Fmt.percent(snapshot.readiness)},'
        '${snapshot.recoveryActive ? 'ya' : 'tidak'}',
      );
    }
    return buffer.toString();
  }
}

final habitActionsProvider = Provider<HabitActions>(HabitActions.new);

/// The notification plan the platform should currently hold.
///
/// Built from the same snapshot the UI reads, so what the app shows and what it
/// schedules cannot drift apart.
final reminderPlanProvider = Provider<List<PlannedReminder>>((ref) {
  ref.watch(dataRevisionProvider);
  final snapshot = ref.watch(repositoryProvider).snapshot;
  final today = ref.watch(todayProvider);

  return planReminders(
    habits: snapshot.habits,
    recoveryDays: snapshot.recoveryDays,
    evaluationMinute: snapshot.evaluationMinute,
    now: DateTime.now(),
    // Seeded by the date: stable while re-planning within a day, different
    // every day, and no stored rotation state to get out of sync.
    evaluationMessageSeed: today.millisecondsSinceEpoch ~/ 86400000,
  );
});
