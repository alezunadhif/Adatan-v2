import '../core/constants/accountability_quotes.dart';
import 'habit_model.dart';

/// One habit as it appears on a single day's checklist.
///
/// The join of a [HabitModel] with that day's log and the day's Recovery Mode
/// state — the exact unit both the Today ledger and the History detail panel
/// render (PRD "Habit Card").
class DailyHabitItem {
  const DailyHabitItem({
    required this.habit,
    this.done = false,
    this.note,
    this.recoveryActive = false,
  });

  final HabitModel habit;
  final bool done;
  final String? note;

  /// Whether Recovery Mode is on for this item's day.
  final bool recoveryActive;

  bool get hasNote => note != null && note!.trim().isNotEmpty;

  String get notePreview => hasNote ? note!.trim() : '';

  /// True when this high-effort habit renders in the adaptive recovery style.
  bool get showsRecoveryAlternative =>
      recoveryActive && habit.hasRecoveryAlternative;

  /// The label to render for [habit] in the current recovery state.
  String get title => habit.titleFor(recoveryActive: recoveryActive);

  /// Substitute shown when Recovery Mode is on and the habit is high effort.
  ///
  /// `null` when no adaptation applies; falls back to the universal
  /// `50% Intensitas / Versi Ringan` wording when the habit carries no
  /// alternative of its own.
  String? get recoveryLabel {
    if (!(recoveryActive && habit.isHighEffort)) return null;
    return habit.recoveryAlternative?.isNotEmpty ?? false
        ? habit.recoveryAlternative!
        : NotificationCopy.recoveryAlternativeFallback;
  }
}
