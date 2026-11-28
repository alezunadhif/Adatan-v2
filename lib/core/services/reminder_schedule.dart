import '../constants/accountability_quotes.dart';
import '../formatting.dart';
import '../../models/habit_model.dart';

/// How a planned reminder repeats once its first occurrence has fired.
enum RepeatRule {
  /// Same weekday and time, every week (`DateTimeComponents.dayOfWeekAndTime`).
  weekly,

  /// Same time, every day (`DateTimeComponents.time`).
  daily,
}

/// One notification the platform should hold, decoupled from any plugin so the
/// scheduling logic stays unit-testable.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.when,
    required this.title,
    required this.body,
    required this.repeat,
  });

  final int id;

  /// First occurrence, in local wall-clock time.
  final DateTime when;

  final String title;
  final String body;
  final RepeatRule repeat;
}

/// Notification id blocks. Kept apart so cancellation stays predictable.
const int _habitIdBase = 1000;
const int _habitIdStride = 10;
const int _evaluationId = 9000;

/// Builds the full notification plan for the current data.
///
/// Two deliberate choices, both forced by the requirements:
///
/// * **Habit reminders repeat weekly** (`RepeatRule.weekly`), so a missing app
///   launch can never silently kill them. The recovery substitution is decided
///   from the recovery state of that reminder's *next* occurrence, because a
///   repeating notification carries one fixed body.
/// * **The daily evaluation repeats daily** with one message picked here. A
///   fixed body is the price of guaranteed delivery; the message is re-rolled
///   on every sync, and this app is opened daily, so the nudge varies in
///   practice.
List<PlannedReminder> planReminders({
  required List<HabitModel> habits,
  required Set<String> recoveryDays,
  required int evaluationMinute,
  required DateTime now,
  int evaluationMessageSeed = 0,
  Iterable<String>? includeHabitIds,
}) {
  final plan = <PlannedReminder>[];
  final allow = includeHabitIds?.toSet();
  var habitSlot = 0;

  for (final habit in habits) {
    if (allow != null && !allow.contains(habit.id)) continue;
    final minuteOfDay = habit.reminderMinute;
    if (minuteOfDay == null || habit.days.isEmpty) continue;

    final hour = minuteOfDay ~/ 60;
    final minute = minuteOfDay % 60;
    final sortedDays = habit.days.toList()..sort();

    for (final weekday in sortedDays) {
      if (weekday < DateTime.monday || weekday > DateTime.sunday) continue;

      // Next occurrence of this weekday at the reminder time; today counts
      // only when the time is still ahead.
      final first = _nextOccurrence(now, weekday, hour, minute);
      final usesRecovery =
          habit.hasRecoveryAlternative &&
          recoveryDays.contains(Fmt.isoDate(first));

      plan.add(
        PlannedReminder(
          id: _habitIdBase + habitSlot * _habitIdStride,
          when: first,
          title: NotificationCopy.habitTitle,
          body: usesRecovery
              ? NotificationCopy.habitRecoveryBody(habit.recoveryAlternative!)
              : NotificationCopy.habitBody(habit.title),
          repeat: RepeatRule.weekly,
        ),
      );
      habitSlot++;
    }
  }

  // Evaluation: today at the reminder time if still ahead, otherwise tomorrow.
  final evaluationFirst = _nextDailyOccurrence(now, evaluationMinute);
  plan.add(
    PlannedReminder(
      id: _evaluationId,
      when: evaluationFirst,
      title: NotificationCopy.evaluationTitle,
      body: AccountabilityQuotes.evaluationMessage(evaluationMessageSeed),
      repeat: RepeatRule.daily,
    ),
  );

  return plan;
}

/// Whether [minuteOfDay] can still be scheduled for [now]'s date.
bool _isAhead(DateTime now, int hour, int minute) {
  final candidate = DateTime(now.year, now.month, now.day, hour, minute);
  return candidate.isAfter(now);
}

DateTime _nextOccurrence(DateTime now, int weekday, int hour, int minute) {
  var daysAhead = (weekday - now.weekday) % 7;
  if (daysAhead < 0) daysAhead += 7;
  if (daysAhead == 0 && !_isAhead(now, hour, minute)) daysAhead = 7;
  final day = DateTime(now.year, now.month, now.day).add(
    Duration(days: daysAhead),
  );
  return DateTime(day.year, day.month, day.day, hour, minute);
}

DateTime _nextDailyOccurrence(DateTime now, int minuteOfDay) {
  final hour = minuteOfDay ~/ 60;
  final minute = minuteOfDay % 60;
  final today = DateTime(now.year, now.month, now.day, hour, minute);
  if (today.isAfter(now)) return today;
  final tomorrow = DateTime(now.year, now.month, now.day).add(
    const Duration(days: 1),
  );
  return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, hour, minute);
}
