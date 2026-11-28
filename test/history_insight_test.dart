import 'package:flutter_application_adatan/core/database/database_helper.dart';
import 'package:flutter_application_adatan/models/habit_model.dart';
import 'package:flutter_application_adatan/providers/habit_provider.dart';
import 'package:flutter_application_adatan/providers/history_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The weak-spot insight must be earned: it only names a weekday once there is
/// enough logged history to mean anything.
void main() {
  sqfliteFfiInit();

  final today = DateTime(2026, 11, 24);

  ProviderContainer container(DatabaseHelper repo) {
    final c = ProviderContainer(
      overrides: [repositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<DatabaseHelper> repoWithDailyHabit() async {
    final repo = await DatabaseHelper.openInMemory(today: today);
    repo.addHabit(
      const HabitModel(
        id: 'a',
        title: 'Jalan Kaki 30 Menit',
        block: TimeBlock.pagi,
        hour: 6,
        minute: 0,
        days: <int>{1, 2, 3, 4, 5, 6, 7},
      ),
    );
    return repo;
  }

  test('names the lowest-consistency weekday, with the slot denominator', () async {
    final repo = await repoWithDailyHabit();
    addTearDown(repo.close);

    // Two weeks of history with every Friday skipped.
    for (var offset = 0; offset < 14; offset++) {
      final day = today.subtract(Duration(days: offset));
      if (day.weekday == DateTime.friday) continue;
      repo.setHabitDone('a', true, day);
    }

    final insight = container(repo).read(weekdayInsightProvider);
    expect(insight.stats, hasLength(7));
    expect(insight.hasEnoughData, isTrue);
    expect(insight.weakest, isNotNull);
    expect(insight.weakest!.longLabel, 'Jumat');
    expect(insight.weakest!.scheduledSlots, 2);
    expect(insight.weakest!.completedSlots, 0);
    expect(
      insight.message,
      'Titik Rawan: Hari Jumat memiliki tingkat konsistensi terendah (0%).',
    );
  });

  test('says consistency is even when there is nothing to analyse', () async {
    final repo = await repoWithDailyHabit();
    addTearDown(repo.close);

    final insight = container(repo).read(weekdayInsightProvider);
    expect(insight.hasEnoughData, isFalse);
    expect(insight.weakest, isNull);
    expect(insight.message, 'Konsistensi merata di semua hari.');
  });

  test('a handful of logged days is not enough to name a weak spot', () async {
    final repo = await repoWithDailyHabit();
    addTearDown(repo.close);

    // Two good days only: below the minimum sample.
    repo.setHabitDone('a', true, DateTime(2026, 11, 23));
    repo.setHabitDone('a', true, today);

    final insight = container(repo).read(weekdayInsightProvider);
    expect(insight.hasEnoughData, isFalse);
    expect(insight.message, 'Konsistensi merata di semua hari.');
  });
}
