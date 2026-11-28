import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_adatan/core/constants/default_templates.dart';
import 'package:flutter_application_adatan/core/database/database_helper.dart';
import 'package:flutter_application_adatan/core/formatting.dart';
import 'package:flutter_application_adatan/models/habit_draft.dart';
import 'package:flutter_application_adatan/models/habit_log_model.dart';
import 'package:flutter_application_adatan/models/habit_model.dart';
import 'package:flutter_application_adatan/models/readiness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  final today = DateTime(2026, 11, 24);

  HabitModel habit(
    String id, {
    Set<int>? days,
    TimeBlock block = TimeBlock.pagi,
    int hour = 5,
    int minute = 0,
    bool isHighEffort = false,
    String? recoveryAlternative,
  }) {
    return HabitModel(
      id: id,
      title: 'Habit $id',
      block: block,
      hour: hour,
      minute: minute,
      days: days ?? <int>{1, 2, 3, 4, 5, 6, 7},
      isHighEffort: isHighEffort,
      recoveryAlternative: recoveryAlternative,
    );
  }

  /// Fresh SQLite database containing exactly [habits] — nothing is seeded.
  Future<DatabaseHelper> repoWith(List<HabitModel> habits) async {
    final repo = await DatabaseHelper.openInMemory(today: today);
    for (final h in habits) {
      repo.addHabit(h);
    }
    return repo;
  }

  group('zero-seed database', () {
    test('a fresh install starts with no habits and no settings', () async {
      final repo = await DatabaseHelper.openInMemory(today: today);
      addTearDown(repo.close);
      expect(repo.snapshot.habits, isEmpty);
      expect(repo.snapshot.logs, isEmpty);
      expect(repo.snapshot.milestoneTitle, isNull);
      expect(repo.snapshot.milestoneDate, isNull);
      expect(repo.snapshot.showMilestone, isTrue);
      expect(repo.snapshot.evaluationMinute, defaultEvaluationMinute);
      expect(repo.currentStreak, 0);
      expect(repo.snapshotFor(today).hasData, isFalse);
    });

    test('reopening the same file does not create habits', () async {
      final dir = await Directory.systemTemp.createTemp('adatan_v2_db_');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/$adatanDatabaseFileName';

      final first = await DatabaseHelper.open(
        path: path,
        factory: databaseFactoryFfi,
      );
      expect(first.snapshot.habits, isEmpty);
      await first.close();

      final second = await DatabaseHelper.open(
        path: path,
        factory: databaseFactoryFfi,
      );
      addTearDown(second.close);
      expect(second.snapshot.habits, isEmpty);
    });
  });

  group('starter templates', () {
    test('all three packs are present and neutral', () {
      expect(DefaultTemplates.packs, hasLength(3));
      expect(
        DefaultTemplates.packs.map((pack) => pack.title),
        <String>[
          'Deep Work & Belajar',
          'Basic Fitness & Kesehatan',
          'Rutinitas Harian Dasar',
        ],
      );
      for (final pack in DefaultTemplates.packs) {
        expect(pack.habits, isNotEmpty);
      }
    });

    test('loading a pack twice re-keys the ids instead of clashing', () async {
      final repo = await DatabaseHelper.openInMemory(today: today);
      addTearDown(repo.close);
      final pack = DefaultTemplates.packs.first.habits;

      final first = repo.insertTemplatePack(pack);
      expect(first, hasLength(pack.length));
      final second = repo.insertTemplatePack(pack);

      expect(repo.snapshot.habits, hasLength(pack.length * 2));
      final ids = repo.snapshot.habits.map((habit) => habit.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(second.first.id, '${pack.first.id}_2');
    });
  });

  group('schedule', () {
    test('only matches configured ISO weekdays', () {
      final h = habit('a', days: <int>{2, 4});
      expect(h.isScheduledOn(DateTime(2026, 11, 24)), isTrue); // Tuesday
      expect(h.isScheduledOn(DateTime(2026, 11, 25)), isFalse); // Wednesday
      expect(h.isScheduledOn(DateTime(2026, 11, 26)), isTrue); // Thursday
    });

    test('a habit defined today logs on any past date', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      final longAgo = DateTime(2025, 3, 4);
      repo.toggleHabit('a', longAgo);
      expect(repo.isDone('a', longAgo), isTrue);
      expect(repo.snapshotFor(longAgo).done, 1);
    });

    test('ordering is block, then time, then title', () {
      final list = <HabitModel>[
        habit('malam', block: TimeBlock.malam, hour: 21),
        habit('pagi_late', hour: 7),
        habit('pagi_early', hour: 5),
      ]..sort(HabitModel.compare);
      expect(list.map((h) => h.id), <String>[
        'pagi_early',
        'pagi_late',
        'malam',
      ]);
    });
  });

  group('readiness', () {
    test('bands follow documented thresholds', () {
      expect(ReadinessBand.of(1.0, hasData: true), ReadinessBand.optimal);
      expect(ReadinessBand.of(0.8, hasData: true), ReadinessBand.optimal);
      expect(ReadinessBand.of(0.79, hasData: true), ReadinessBand.recovery);
      expect(ReadinessBand.of(0.4, hasData: true), ReadinessBand.recovery);
      expect(ReadinessBand.of(0.39, hasData: true), ReadinessBand.rest);
      expect(ReadinessBand.of(0.9, hasData: false), ReadinessBand.noData);
    });

    test('snapshot ignores habits not scheduled that day', () async {
      final repo = await repoWith(<HabitModel>[
        habit('mon', days: <int>{1}),
        habit('tue', days: <int>{2}),
        habit('tue2', days: <int>{2}),
      ]);
      addTearDown(repo.close);
      expect(repo.snapshotFor(today).total, 2);
      expect(repo.snapshotFor(today).readiness, 0);
      repo.toggleHabit('tue', today);
      expect(repo.snapshotFor(today).readiness, 0.5);
      expect(repo.snapshotFor(today).band, ReadinessBand.recovery);
    });
  });

  group('mutations', () {
    test('toggling twice leaves no log row behind', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      repo.toggleHabit('a', today);
      expect(repo.isDone('a', today), isTrue);
      repo.toggleHabit('a', today);
      expect(repo.isDone('a', today), isFalse);
      expect(repo.snapshot.logs, isEmpty);
    });

    test('a past day accepts completion and a note for that day only', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      final yesterday = today.subtract(const Duration(days: 1));

      repo.toggleHabit('a', yesterday);
      expect(repo.isDone('a', yesterday), isTrue);
      expect(repo.snapshotFor(yesterday).done, 1);
      expect(repo.isDone('a', today), isFalse);

      repo.saveNote('a', 'Form siku rapat', yesterday);
      expect(repo.snapshot.noteFor('a', yesterday), 'Form siku rapat');
      expect(repo.snapshot.noteFor('a', today), isNull);

      expect(repo.snapshot.logs.keys, <String>[
        HabitLogModel.keyFor('a', yesterday),
      ]);

      repo.toggleHabit('a', yesterday);
      expect(repo.isDone('a', yesterday), isFalse);
      expect(repo.snapshotFor(yesterday).done, 0);
    });

    test('notes trim, persist, and clear', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      repo.saveNote('a', '  Pace 5:45  ', today);
      expect(repo.snapshot.noteFor('a', today), 'Pace 5:45');
      repo.saveNote('a', '   ', today);
      expect(repo.snapshot.noteFor('a', today), isNull);
      expect(repo.snapshot.logs, isEmpty);
    });

    test('recovery is per day and preserves completion', () async {
      final repo = await repoWith(<HabitModel>[
        habit('heavy', isHighEffort: true, recoveryAlternative: 'Jalan Santai'),
      ]);
      addTearDown(repo.close);
      repo.toggleHabit('heavy', today);
      repo.setRecovery(today, true);
      expect(repo.snapshotFor(today).recoveryActive, isTrue);
      expect(repo.isDone('heavy', today), isTrue);
      final yesterday = today.subtract(const Duration(days: 1));
      expect(repo.snapshotFor(yesterday).recoveryActive, isFalse);
    });

    test('deleting a habit cascades its logs', () async {
      final repo = await repoWith(<HabitModel>[habit('a'), habit('b')]);
      addTearDown(repo.close);
      repo.toggleHabit('a', today);
      repo.deleteHabit('a');
      expect(repo.habitsFor(today), hasLength(1));
      expect(repo.snapshotFor(today).done, 0);
    });

    test('habit CRUD round-trips schedule and the high-effort flag', () async {
      final repo = await repoWith(<HabitModel>[]);
      addTearDown(repo.close);
      repo.addHabit(
        habit(
          'x',
          days: <int>{1, 3},
          hour: 6,
          minute: 45,
          block: TimeBlock.malam,
          isHighEffort: true,
          recoveryAlternative: 'Dead Hang 1 Menit',
        ),
      );
      final stored = repo.snapshot.habitById('x')!;
      expect(stored.days, <int>{1, 3});
      expect(stored.timeLabel, '06:45');
      expect(stored.block, TimeBlock.malam);
      expect(stored.isHighEffort, isTrue);
      expect(stored.recoveryAlternative, 'Dead Hang 1 Menit');
      expect(stored.hasRecoveryAlternative, isTrue);
      expect(
        stored.titleFor(recoveryActive: true),
        'Dead Hang 1 Menit',
      );

      repo.updateHabit(stored.copyWith(title: 'Renamed'));
      expect(repo.snapshot.habitById('x')!.title, 'Renamed');
    });

    test('reminder minute round-trips', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      repo.setReminderMinute('a', 375);
      expect(repo.snapshot.habitById('a')!.reminderMinute, 375);
      expect(repo.snapshot.habitById('a')!.reminderLabel, '06:15');
      repo.setReminderMinute('a', null);
      expect(repo.snapshot.habitById('a')!.reminderMinute, isNull);
    });

    test('pausing a habit hides it from the checklist, keeping its logs',
        () async {
      final repo = await repoWith(<HabitModel>[habit('a'), habit('b')]);
      addTearDown(repo.close);
      repo.toggleHabit('a', today);
      repo.setHabitActive('a', false);

      expect(repo.habitsFor(today), hasLength(1));
      expect(repo.snapshotFor(today).total, 1);
      // History is untouched: the log is still there for the paused habit.
      expect(repo.isDone('a', today), isTrue);
      expect(repo.allHabits, hasLength(2));
      expect(repo.getWeekdayCompletionStats(today: today)[today.weekday - 1]
          .scheduledSlots, 1);

      repo.setHabitActive('a', true);
      expect(repo.habitsFor(today), hasLength(2));
    });

    test('reset leaves the database empty, not re-seeded', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      repo.toggleHabit('a', today);
      repo.setMilestoneTitle('Half Marathon');
      repo.setMilestoneDate(DateTime(2027, 5, 1));

      repo.resetAll();

      expect(repo.snapshot.habits, isEmpty);
      expect(repo.snapshot.logs, isEmpty);
      expect(repo.snapshot.milestoneTitle, isNull);
      expect(repo.snapshot.milestoneDate, isNull);
      expect(repo.snapshot.evaluationMinute, defaultEvaluationMinute);
      expect(Fmt.parseIsoDate(repo.snapshot.todayKey), today);
    });
  });

  group('milestone settings', () {
    test('title, date, visibility and evening time persist through meta',
        () async {
      final dir = await Directory.systemTemp.createTemp('adatan_meta_');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/$adatanDatabaseFileName';

      final first = await DatabaseHelper.open(
        path: path,
        factory: databaseFactoryFfi,
      );
      first.setMilestoneTitle('  Half Marathon  ');
      first.setMilestoneDate(DateTime(2027, 5, 1, 13, 30));
      first.setShowMilestone(false);
      first.setEvaluationMinute(20 * 60 + 15);
      await first.flush();
      await first.close();

      final second = await DatabaseHelper.open(
        path: path,
        factory: databaseFactoryFfi,
      );
      addTearDown(second.close);
      expect(second.snapshot.milestoneTitle, 'Half Marathon');
      expect(second.snapshot.milestoneDate, DateTime(2027, 5, 1));
      expect(second.snapshot.showMilestone, isFalse);
      expect(second.snapshot.evaluationMinute, 20 * 60 + 15);
    });

    test('clearing the target removes both title and date', () async {
      final repo = await repoWith(<HabitModel>[]);
      addTearDown(repo.close);
      repo.setMilestoneTitle('Ujian Sertifikasi');
      repo.setMilestoneDate(DateTime(2027, 1, 1));
      repo.setMilestoneTitle(null);
      repo.setMilestoneDate(null);
      expect(repo.snapshot.milestoneTitle, isNull);
      expect(repo.snapshot.milestoneDate, isNull);
    });
  });

  group('weekday weak-spot stats', () {
    test('the denominator counts issue slots, not just completed days',
        () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);

      // Two full weeks ending on `today`; every day logged except Fridays.
      for (var offset = 0; offset < 14; offset++) {
        final day = today.subtract(Duration(days: offset));
        if (day.weekday == DateTime.friday) continue;
        repo.setHabitDone('a', true, day);
      }

      final stats = repo.getWeekdayCompletionStats(today: today);
      expect(stats, hasLength(7));
      final friday = stats[DateTime.friday - 1];
      expect(friday.weekday, DateTime.friday);
      expect(friday.scheduledSlots, 2);
      expect(friday.completedSlots, 0);
      expect(friday.activeDays, 0);
      expect(friday.rate, 0);
      expect(friday.shortLabel, 'Jum');

      final monday = stats[DateTime.monday - 1];
      expect(monday.scheduledSlots, 2);
      expect(monday.completedSlots, 2);
      expect(monday.rate, 1);
    });

    test('no habits means no slots to divide by', () async {
      final repo = await repoWith(<HabitModel>[]);
      addTearDown(repo.close);
      final stats = repo.getWeekdayCompletionStats(today: today);
      expect(stats.every((stat) => !stat.hasData), isTrue);
      expect(stats.every((stat) => stat.rate == 0), isTrue);
    });
  });

  group('backup', () {
    test('plain JSON round-trips habits, logs, recovery and settings',
        () async {
      final source = await repoWith(<HabitModel>[
        habit('a', days: <int>{1, 3}, isHighEffort: true, recoveryAlternative: 'Ringan'),
        habit('b', block: TimeBlock.malam, hour: 21),
      ]);
      addTearDown(source.close);
      source.toggleHabit('a', today);
      source.saveNote('a', 'catatan', today);
      source.setRecovery(today, true);
      source.setMilestoneTitle('Half Marathon');
      source.setMilestoneDate(DateTime(2027, 5, 1));
      source.setShowMilestone(false);
      source.setEvaluationMinute(20 * 60);
      final json = source.exportBackupJson();

      final target = await repoWith(<HabitModel>[habit('stale')]);
      addTearDown(target.close);
      await target.importBackup(
        Map<String, Object?>.from(jsonDecode(json) as Map<Object?, Object?>),
      );

      expect(target.snapshot.habits, hasLength(2));
      expect(target.snapshot.habitById('a')!.isHighEffort, isTrue);
      expect(target.snapshot.habitById('a')!.recoveryAlternative, 'Ringan');
      expect(target.snapshot.noteFor('a', today), 'catatan');
      expect(target.isDone('a', today), isTrue);
      expect(target.snapshot.recoveryDays, contains(Fmt.isoDate(today)));
      expect(target.snapshot.milestoneTitle, 'Half Marathon');
      expect(target.snapshot.milestoneDate, DateTime(2027, 5, 1));
      expect(target.snapshot.showMilestone, isFalse);
      expect(target.snapshot.evaluationMinute, 20 * 60);
      // The replaced habit is gone.
      expect(target.snapshot.habitById('stale'), isNull);
    });

    test('import refuses a foreign payload', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      expect(
        () => repo.importBackup(<String, Object?>{'format': 'other'}),
        throwsA(isA<FormatException>()),
      );
      expect(repo.snapshot.habits, hasLength(1));
    });
  });

  group('streak', () {
    test('counts consecutive qualifying days, gap stops it', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      repo.toggleHabit('a', today);
      repo.toggleHabit('a', today.subtract(const Duration(days: 1)));
      repo.toggleHabit('a', today.subtract(const Duration(days: 3)));
      expect(repo.currentStreak, 2);
    });

    test('unfinished today does not break the streak', () async {
      final repo = await repoWith(<HabitModel>[habit('a')]);
      addTearDown(repo.close);
      repo.toggleHabit('a', today.subtract(const Duration(days: 1)));
      expect(repo.currentStreak, 1);
    });
  });

  group('month aggregates', () {
    test('ratio averages only logged days; active days need one completion',
        () async {
      final repo = await repoWith(<HabitModel>[habit('a'), habit('b')]);
      addTearDown(repo.close);
      final nov1 = DateTime(2026, 11, 1);
      final nov2 = DateTime(2026, 11, 2);
      repo.toggleHabit('a', nov1);
      repo.toggleHabit('b', nov1);
      repo.toggleHabit('a', nov2);
      expect(repo.ratioForMonth(nov1), closeTo(0.75, 1e-9));
      expect(repo.completedDaysForMonth(nov1), 2);
    });
  });

  group('draft conversion', () {
    test('generates a collision-free id and keeps order fields', () {
      final draft = HabitDraft(
        title: 'Latihan Beban 25 Menit',
        block: TimeBlock.siangSore,
        hour: 16,
        minute: 30,
        days: <int>{2, 4},
        isHighEffort: true,
        recoveryAlternative: 'Peregangan Ringan',
        reminderMinute: 990,
      );
      final first = draft.toHabit(<String>{});
      final second = draft.toHabit(<String>{first.id});
      expect(first.id, isNot(second.id));
      expect(first.title, 'Latihan Beban 25 Menit');
      expect(first.reminderMinute, 990);
      expect(first.days, <int>{2, 4});
      expect(first.isHighEffort, isTrue);
      expect(first.recoveryAlternative, 'Peregangan Ringan');
    });

    test('applyTo keeps the existing id and clears an unused alternative', () {
      final existing = habit('keep');
      final draft = HabitDraft(
        title: 'Baru',
        block: TimeBlock.malam,
        hour: 20,
        minute: 0,
        days: <int>{1},
        isHighEffort: false,
        recoveryAlternative: 'diabaikan',
      );
      final merged = draft.applyTo(existing);
      expect(merged.id, 'keep');
      expect(merged.title, 'Baru');
      expect(merged.recoveryAlternative, isNull);
    });
  });

  group('log keys', () {
    test('keyFor is stable and date-scoped', () {
      expect(
        HabitLogModel.keyFor('a', DateTime(2026, 11, 24)),
        'a_2026-11-24',
      );
      expect(
        HabitLogModel.keyFor('a', DateTime(2026, 11, 24)),
        isNot(HabitLogModel.keyFor('a', DateTime(2026, 11, 25))),
      );
    });
  });
}
