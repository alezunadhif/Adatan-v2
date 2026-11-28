import '../models/readiness.dart';

/// Derived aggregate for a single day. Never persisted.
class DaySnapshot {
  const DaySnapshot({
    required this.date,
    required this.done,
    required this.total,
    required this.recoveryActive,
  });

  final DateTime date;

  /// Habits completed that day (counted only if applicable to that weekday).
  final int done;

  /// Habits applicable to that weekday.
  final int total;

  final bool recoveryActive;

  bool get hasData => total > 0;

  /// Completion ratio in `0..1`; `0` when nothing is scheduled.
  double get readiness => total == 0 ? 0 : done / total;

  ReadinessBand get band =>
      ReadinessBand.of(readiness, hasData: hasData);

  bool get isComplete => total > 0 && done == total;
}
