/// Completion record for one habit on one day.
///
/// Missing log == not done, no note. Logs are immutable; mutations replace them.
class HabitLogModel {
  const HabitLogModel({
    required this.habitId,
    required this.date,
    this.done = false,
    this.note,
  });

  final String habitId;

  /// Local midnight of the day the log belongs to.
  final DateTime date;

  final bool done;
  final String? note;

  bool get hasNote => note != null && note!.trim().isNotEmpty;

  /// Composite map key: `habitId|yyyy-MM-dd`.
  String get key => keyFor(habitId, date);

  static String _dateKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  static String keyFor(String habitId, DateTime day) =>
      '${habitId}_${_dateKey(day)}';

  /// `2026-11-24` — the canonical day key.
  static String dayKey(DateTime day) => _dateKey(day);

  HabitLogModel copyWith({bool? done, String? note, bool clearNote = false}) {
    return HabitLogModel(
      habitId: habitId,
      date: date,
      done: done ?? this.done,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  /// Logs with neither completion nor a note carry no information.
  bool get isEmpty => !done && !hasNote;

  Map<String, Object?> toMap() => <String, Object?>{
    'habit_id': habitId,
    'day': _dateKey(date),
    'done': done,
    'note': hasNote ? note!.trim() : null,
  };

  static HabitLogModel fromMap(Map<String, Object?> map) {
    final raw = map['day'] as String? ?? '';
    final parts = raw.split('-');
    final date = parts.length == 3
        ? DateTime(
            int.tryParse(parts[0]) ?? 1970,
            int.tryParse(parts[1]) ?? 1,
            int.tryParse(parts[2]) ?? 1,
          )
        : DateTime(1970);
    return HabitLogModel(
      habitId: map['habit_id'] as String? ?? '',
      date: date,
      done: map['done'] as bool? ?? false,
      note: map['note'] as String?,
    );
  }
}
