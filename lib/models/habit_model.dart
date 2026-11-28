/// Time blocks that structure the daily checklist (PRD `PAGI`, `SIANG / SORE`,
/// `MALAM`).
enum TimeBlock {
  pagi('Pagi', 'Pagi'),
  siangSore('Siang / Sore', 'Siang/Sore'),
  malam('Malam', 'Malam');

  const TimeBlock(this.sectionLabel, this.pillLabel);

  /// Section heading in the Today ledger.
  final String sectionLabel;

  /// Short label inside the add-habit sheet pills.
  final String pillLabel;
}

/// A recurring protocol item the user executes on scheduled weekdays.
///
/// Plain Dart with manual [toMap]/[fromMap] — no code generation anywhere in
/// this project. The map is the logical shape; the SQLite layer owns the
/// column encoding (see `DatabaseHelper._habitToRow`).
class HabitModel {
  const HabitModel({
    required this.id,
    required this.title,
    required this.block,
    required this.hour,
    required this.minute,
    required this.days,
    this.isHighEffort = false,
    this.recoveryAlternative,
    this.unitLabel,
    this.reminderMinute,
    this.isActive = true,
  });

  final String id;
  final String title;
  final TimeBlock block;
  final int hour;
  final int minute;

  /// ISO weekdays (`1` = Monday … `7` = Sunday) the habit is scheduled on.
  final Set<int> days;

  /// True when the habit is a high-intensity load that must adapt during
  /// Recovery Mode. Persisted as `is_high_effort`.
  final bool isHighEffort;

  /// Substitute title shown when Recovery Mode is active. Persisted as
  /// `recovery_alternative`.
  final String? recoveryAlternative;

  /// Optional target readout, e.g. `4 Butir` or `45 soal`.
  final String? unitLabel;

  /// Minute of day for the stored habit reminder, or null when unset.
  final int? reminderMinute;

  /// Whether the habit appears in the daily checklist. Persisted as
  /// `is_active`; `ManageHabitsScreen` toggles it without deleting history.
  final bool isActive;

  /// `06:00` for the stored reminder, or null when unset.
  String? get reminderLabel {
    final value = reminderMinute;
    if (value == null) return null;
    return '${(value ~/ 60).toString().padLeft(2, '0')}:'
        '${(value % 60).toString().padLeft(2, '0')}';
  }

  /// `05:00` — the time badge on the habit card.
  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  bool isScheduledOn(DateTime day) => days.contains(day.weekday);

  bool get hasRecoveryAlternative =>
      isHighEffort && (recoveryAlternative?.isNotEmpty ?? false);

  /// The title to render for [recoveryActive] state on this habit.
  String titleFor({required bool recoveryActive}) =>
      recoveryActive && hasRecoveryAlternative
      ? recoveryAlternative!
      : title;

  HabitModel copyWith({
    String? title,
    TimeBlock? block,
    int? hour,
    int? minute,
    Set<int>? days,
    bool? isHighEffort,
    String? recoveryAlternative,
    bool clearRecoveryAlternative = false,
    String? unitLabel,
    int? reminderMinute,
    bool clearReminder = false,
    bool? isActive,
  }) {
    return HabitModel(
      id: id,
      title: title ?? this.title,
      block: block ?? this.block,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      days: days ?? this.days,
      isHighEffort: isHighEffort ?? this.isHighEffort,
      recoveryAlternative: clearRecoveryAlternative
          ? null
          : (recoveryAlternative ?? this.recoveryAlternative),
      unitLabel: unitLabel ?? this.unitLabel,
      reminderMinute: clearReminder
          ? null
          : (reminderMinute ?? this.reminderMinute),
      isActive: isActive ?? this.isActive,
    );
  }

  /// Same habit under a different [id] — used when a template or a backup is
  /// inserted under a collision-free key.
  HabitModel withId(String id) => HabitModel(
    id: id,
    title: title,
    block: block,
    hour: hour,
    minute: minute,
    days: days,
    isHighEffort: isHighEffort,
    recoveryAlternative: recoveryAlternative,
    unitLabel: unitLabel,
    reminderMinute: reminderMinute,
    isActive: isActive,
  );

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'title': title,
    'block': block.name,
    'hour': hour,
    'minute': minute,
    'days': days.toList()..sort(),
    'is_high_effort': isHighEffort,
    'recovery_alternative': recoveryAlternative,
    'unit_label': unitLabel,
    'reminder_minute': reminderMinute,
    'is_active': isActive,
  };

  static HabitModel fromMap(Map<String, Object?> map) {
    final rawDays = map['days'];
    final days = <int>{};
    if (rawDays is List) {
      for (final value in rawDays) {
        if (value is int && value >= 1 && value <= 7) days.add(value);
      }
    } else if (rawDays is String) {
      for (final part in rawDays.split(',')) {
        final value = int.tryParse(part.trim());
        if (value != null && value >= 1 && value <= 7) days.add(value);
      }
    }
    final blockName = map['block'];
    return HabitModel(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      block: TimeBlock.values.firstWhere(
        (b) => b.name == blockName,
        orElse: () => TimeBlock.pagi,
      ),
      hour: (map['hour'] as num?)?.toInt() ?? 0,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      days: days,
      isHighEffort: map['is_high_effort'] as bool? ?? false,
      recoveryAlternative: map['recovery_alternative'] as String?,
      unitLabel: map['unit_label'] as String?,
      reminderMinute: (map['reminder_minute'] as num?)?.toInt(),
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  /// Ordering inside the ledger: block first, then clock time, then title.
  static int compare(HabitModel a, HabitModel b) {
    final byBlock = a.block.index.compareTo(b.block.index);
    if (byBlock != 0) return byBlock;
    final byHour = a.hour.compareTo(b.hour);
    if (byHour != 0) return byHour;
    final byMinute = a.minute.compareTo(b.minute);
    if (byMinute != 0) return byMinute;
    return a.title.compareTo(b.title);
  }
}
