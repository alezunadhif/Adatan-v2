/// Completion aggregate for one ISO weekday, used by the History weak-spot
/// insight (`PRD.md` §3 Screen 2).
///
/// The denominator is the number of habit slots that were *scheduled* on that
/// weekday across the analysis window, so a weekday the user has barely used is
/// not flattered by a high ratio of one good day.
class WeekdayStat {
  const WeekdayStat({
    required this.weekday,
    required this.scheduledSlots,
    required this.completedSlots,
    required this.activeDays,
  });

  /// ISO weekday: `1` = Monday … `7` = Sunday.
  final int weekday;

  /// Habit slots scheduled on this weekday inside the window.
  final int scheduledSlots;

  /// Of those, how many were completed.
  final int completedSlots;

  /// Days in the window that recorded at least one completion.
  final int activeDays;

  /// Completion rate in `0..1`; `0` when nothing was scheduled.
  double get rate => scheduledSlots == 0 ? 0 : completedSlots / scheduledSlots;

  bool get hasData => scheduledSlots > 0;

  /// Percentage rounded to a whole number, for the insight sentence.
  int get percent => (rate * 100).round();

  /// `Sen` … `Min`.
  String get shortLabel => _short[weekday - 1];

  /// `Senin` … `Minggu`.
  String get longLabel => _long[weekday - 1];

  static const List<String> _short = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _long = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  /// Every ISO weekday, in calendar order.
  static const List<int> allWeekdays = <int>[1, 2, 3, 4, 5, 6, 7];

  Map<String, Object?> toMap() => <String, Object?>{
    'weekday': weekday,
    'scheduled_slots': scheduledSlots,
    'completed_slots': completedSlots,
    'active_days': activeDays,
  };

  static WeekdayStat fromMap(Map<String, Object?> map) => WeekdayStat(
    weekday: (map['weekday'] as num?)?.toInt() ?? 1,
    scheduledSlots: (map['scheduled_slots'] as num?)?.toInt() ?? 0,
    completedSlots: (map['completed_slots'] as num?)?.toInt() ?? 0,
    activeDays: (map['active_days'] as num?)?.toInt() ?? 0,
  );
}
