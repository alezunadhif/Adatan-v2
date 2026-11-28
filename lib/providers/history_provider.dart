import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/formatting.dart';
import '../models/daily_habit_item.dart';
import '../models/day_snapshot.dart';
import '../models/readiness.dart';
import '../models/weekday_stat.dart';
import 'habit_provider.dart';

/// Month-level aggregates for the History screen.
class MonthSummary {
  const MonthSummary({
    required this.anchor,
    required this.days,
    required this.tiles,
    required this.streak,
    required this.ratio,
    required this.completedDays,
    required this.elapsedDays,
    required this.canGoForward,
  });

  final DateTime anchor;
  final List<DaySnapshot> days;
  final List<MetricTileData> tiles;
  final int streak;
  final double ratio;
  final int completedDays;
  final int elapsedDays;
  final bool canGoForward;
}

/// Plain data for the three metric tiles, ordered streak / ratio / active days.
class MetricTileData {
  const MetricTileData({
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
    required this.captionAccent,
    required this.icon,
  });

  final String label;
  final String value;
  final String? unit;
  final String caption;
  final TileAccent captionAccent;
  final TileIcon icon;
}

enum TileAccent { primary, secondary }
enum TileIcon { streak, ratio, completed }

final monthAnchorProvider = NotifierProvider<MonthAnchor, DateTime>(
  MonthAnchor.new,
);

class MonthAnchor extends Notifier<DateTime> {
  @override
  DateTime build() {
    final today = ref.watch(todayProvider);
    return DateTime(today.year, today.month);
  }

  void shift(int months) {
    state = DateTime(state.year, state.month + months);
  }

  void reset() {
    final today = ref.read(todayProvider);
    state = DateTime(today.year, today.month);
  }
}

final monthSummaryProvider = Provider<MonthSummary>((ref) {
  ref.watch(dataRevisionProvider);
  final repo = ref.watch(repositoryProvider);
  final anchor = ref.watch(monthAnchorProvider);
  final today = ref.watch(todayProvider);

  final days = repo
      .daysOfMonth(anchor)
      .map(repo.snapshotFor)
      .toList(growable: false);
  final streak = repo.currentStreak;
  final ratio = repo.ratioForMonth(anchor);
  final completed = repo.completedDaysForMonth(anchor);
  final elapsed = repo.elapsedDaysForMonth(anchor);

  return MonthSummary(
    anchor: anchor,
    days: days,
    streak: streak,
    ratio: ratio,
    completedDays: completed,
    elapsedDays: elapsed,
    canGoForward: anchor.isBefore(DateTime(today.year, today.month)),
    tiles: <MetricTileData>[
      MetricTileData(
        label: 'Current Streak',
        value: '$streak',
        unit: 'hari',
        caption: 'Hari beruntun ≥80%',
        captionAccent: TileAccent.primary,
        icon: TileIcon.streak,
      ),
      MetricTileData(
        label: 'Konsistensi',
        value: Fmt.percent(ratio),
        unit: null,
        caption: ReadinessBand.of(ratio, hasData: elapsed > 0).label,
        captionAccent: TileAccent.secondary,
        icon: TileIcon.ratio,
      ),
      MetricTileData(
        label: 'Hari Aktif',
        value: '$completed',
        unit: '/$elapsed',
        caption: 'Hari dengan progres',
        captionAccent: TileAccent.secondary,
        icon: TileIcon.completed,
      ),
    ],
  );
});

/// Detail rows for the day selected in the history heatmap.
class DayDetail {
  const DayDetail({required this.snapshot, required this.rows});

  final DaySnapshot snapshot;
  final List<DailyHabitItem> rows;
}

final dayDetailProvider = Provider.family<DayDetail, DateTime>((ref, day) {
  ref.watch(dataRevisionProvider);
  final repo = ref.watch(repositoryProvider);
  final snapshot = repo.snapshot;
  final recoveryActive = snapshot.recoveryDays.contains(Fmt.isoDate(day));
  final rows = repo
      .habitsFor(day)
      .map(
        (habit) => DailyHabitItem(
          habit: habit,
          done: repo.isDone(habit.id, day),
          note: snapshot.noteFor(habit.id, day),
          recoveryActive: recoveryActive,
        ),
      )
      .toList(growable: false);
  return DayDetail(snapshot: repo.snapshotFor(day), rows: rows);
});

/// Weekday weak-spot analysis for the History insight card.
class WeekdayInsight {
  const WeekdayInsight({
    required this.stats,
    required this.weakest,
    required this.hasEnoughData,
    required this.message,
  });

  /// One entry per ISO weekday, Monday first.
  final List<WeekdayStat> stats;

  /// Lowest-consistency weekday; null when there is not enough data.
  final WeekdayStat? weakest;

  final bool hasEnoughData;

  /// Ready-to-render sentence from `PRD.md` §3 (Screen 2).
  final String message;
}

/// Below this many logged day-slots the analysis is noise, and the card says so
/// instead of naming a "weak spot" off one bad afternoon.
const int _minimumActiveDays = 5;

final weekdayInsightProvider = Provider<WeekdayInsight>((ref) {
  ref.watch(dataRevisionProvider);
  final repo = ref.watch(repositoryProvider);
  final today = ref.watch(todayProvider);
  final stats = repo.getWeekdayCompletionStats(today: today);

  final active = stats.where((stat) => stat.hasData).toList();
  final totalActiveDays = active.fold<int>(
    0,
    (sum, stat) => sum + stat.activeDays,
  );
  final enough = active.length >= 3 && totalActiveDays >= _minimumActiveDays;

  WeekdayStat? weakest;
  if (enough) {
    for (final stat in active) {
      if (weakest == null || stat.rate < weakest.rate) weakest = stat;
    }
    // A perfectly even week has no weak spot worth flagging.
    if (weakest != null && weakest.rate >= 0.995) weakest = null;
  }

  final message = weakest == null
      ? 'Konsistensi merata di semua hari.'
      : 'Titik Rawan: Hari ${weakest.longLabel} memiliki tingkat konsistensi '
            'terendah (${weakest.percent}%).';

  return WeekdayInsight(
    stats: stats,
    weakest: weakest,
    hasEnoughData: enough,
    message: message,
  );
});
