import 'habit_model.dart';

/// Draft produced by the add/edit habit sheet, converted into a [HabitModel]
/// on save.
class HabitDraft {
  const HabitDraft({
    required this.title,
    required this.block,
    required this.hour,
    required this.minute,
    required this.days,
    required this.isHighEffort,
    this.recoveryAlternative,
    this.reminderMinute,
  });

  final String title;
  final TimeBlock block;
  final int hour;
  final int minute;
  final Set<int> days;
  final bool isHighEffort;
  final String? recoveryAlternative;

  /// Minute of day for the stored reminder, if any.
  final int? reminderMinute;

  /// Converts the draft into a persisted habit with a collision-free id.
  HabitModel toHabit(Set<String> existingIds) {
    final base = _slug(title);
    var candidate = base;
    var suffix = 2;
    while (existingIds.contains(candidate)) {
      candidate = '${base}_$suffix';
      suffix++;
    }
    return HabitModel(
      id: candidate,
      title: title.trim(),
      block: block,
      hour: hour,
      minute: minute,
      days: days,
      isHighEffort: isHighEffort,
      recoveryAlternative: isHighEffort ? recoveryAlternative?.trim() : null,
      reminderMinute: reminderMinute,
    );
  }

  /// Merges this draft onto an existing [habit], keeping its id and ordering.
  HabitModel applyTo(HabitModel habit) {
    return HabitModel(
      id: habit.id,
      title: title.trim(),
      block: block,
      hour: hour,
      minute: minute,
      days: days,
      isHighEffort: isHighEffort,
      recoveryAlternative: isHighEffort
          ? (recoveryAlternative?.trim() ?? habit.recoveryAlternative)
          : null,
      unitLabel: habit.unitLabel,
      reminderMinute: reminderMinute,
      isActive: habit.isActive,
    );
  }

  static String _slug(String value) {
    final lowered = value.trim().toLowerCase();
    final buffer = StringBuffer();
    for (final unit in lowered.codeUnits) {
      final isDigit = unit >= 48 && unit <= 57;
      final isLower = unit >= 97 && unit <= 122;
      if (isDigit || isLower) {
        buffer.writeCharCode(unit);
      } else if (buffer.isNotEmpty && !buffer.toString().endsWith('_')) {
        buffer.write('_');
      }
    }
    var slug = buffer.toString();
    while (slug.endsWith('_')) {
      slug = slug.substring(0, slug.length - 1);
    }
    if (slug.isEmpty) slug = 'habit';
    final unique = DateTime.now().microsecondsSinceEpoch;
    return 'h_${slug.length > 40 ? slug.substring(0, 40) : slug}_$unique';
  }
}
