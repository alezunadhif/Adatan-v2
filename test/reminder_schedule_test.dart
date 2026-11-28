import 'package:flutter_application_adatan/core/constants/accountability_quotes.dart';
import 'package:flutter_application_adatan/core/services/reminder_schedule.dart';
import 'package:flutter_application_adatan/models/habit_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Tuesday 24 Nov 2026, 08:00 local.
  final now = DateTime(2026, 11, 24, 8);

  HabitModel habit(
    String id, {
    int? reminderMinute,
    Set<int>? days,
    String title = 'Lari 5km',
    bool isHighEffort = false,
    String? recoveryAlternative,
  }) {
    return HabitModel(
      id: id,
      title: title,
      block: TimeBlock.pagi,
      hour: 5,
      minute: 0,
      days: days ?? <int>{DateTime.tuesday, DateTime.thursday},
      isHighEffort: isHighEffort,
      recoveryAlternative: recoveryAlternative,
      reminderMinute: reminderMinute,
    );
  }

  List<PlannedReminder> plan(
    List<HabitModel> habits, {
    Set<String>? recovery,
    int seed = 0,
  }) => planReminders(
    habits: habits,
    recoveryDays: recovery ?? <String>{},
    evaluationMinute: 21 * 60,
    now: now,
    evaluationMessageSeed: seed,
  );

  group('channel A — habit reminders', () {
    test('uses the exact title required by the spec', () {
      final p = plan(<HabitModel>[habit('a', reminderMinute: 5 * 60 + 30)]);
      expect(p.first.title, "Waktunya Eksekusi • 'Adatan");
    });

    test('body is "[habit] — Kerjakan sekarang, jaga ritme harianmu."', () {
      final p = plan(<HabitModel>[
        habit('a', reminderMinute: 5 * 60 + 30, title: 'Push-up 10x'),
      ]);
      expect(
        p.first.body,
        'Push-up 10x — Kerjakan sekarang, jaga ritme harianmu.',
      );
    });

    test('schedules only on the selected weekdays, at the habit time', () {
      final p = plan(<HabitModel>[habit('a', reminderMinute: 5 * 60 + 30)]);
      final habitReminders = p.where((r) => r.repeat == RepeatRule.weekly);
      expect(habitReminders, hasLength(2)); // Tuesday + Thursday
      for (final r in habitReminders) {
        expect(r.when.hour, 5);
        expect(r.when.minute, 30);
        expect(
          <int>[DateTime.tuesday, DateTime.thursday],
          contains(r.when.weekday),
        );
        expect(r.when.isAfter(now), isTrue);
      }
    });

    test('a habit with no reminder time is not scheduled', () {
      final p = plan(<HabitModel>[habit('a'), habit('b', reminderMinute: 360)]);
      expect(p.where((r) => r.repeat == RepeatRule.weekly), hasLength(2));
    });

    test('a habit with no active days is not scheduled', () {
      final p = plan(<HabitModel>[
        habit('a', reminderMinute: 360, days: <int>{}),
      ]);
      expect(p.where((r) => r.repeat == RepeatRule.weekly), isEmpty);
    });

    test('a reminder time already past today rolls to next week', () {
      // 04:00 on a Tuesday, now is 08:00 → Tuesday must go to next week.
      final p = plan(<HabitModel>[
        habit('a', reminderMinute: 4 * 60, days: <int>{DateTime.tuesday}),
      ]);
      expect(p.first.when, DateTime(2026, 12, 1, 4));
      expect(p.first.when.isAfter(now), isTrue);
    });

    test('a reminder time still ahead today stays today', () {
      final p = plan(<HabitModel>[
        habit('a', reminderMinute: 10 * 60, days: <int>{DateTime.tuesday}),
      ]);
      expect(p.first.when.day, 24);
      expect(p.first.when.hour, 10);
    });
  });

  group('channel A — recovery substitution', () {
    test('high-effort habit on a recovery day uses the recovery body', () {
      final p = plan(
        <HabitModel>[
          habit(
            'a',
            reminderMinute: 10 * 60,
            days: <int>{DateTime.tuesday},
            title: 'Lari Interval Sprint',
            isHighEffort: true,
            recoveryAlternative: 'Jalan Cepat Aerobik 20 Menit',
          ),
        ],
        recovery: <String>{'2026-11-24'},
      );
      expect(
        p.first.body,
        'Recovery Mode Aktif: Jalan Cepat Aerobik 20 Menit '
        '(atau versi ringan 50%).',
      );
    });

    test('the recovery body is decided per occurrence, not per habit', () {
      // Tuesday is a recovery day; Thursday is not.
      final p = plan(
        <HabitModel>[
          habit(
            'a',
            reminderMinute: 10 * 60,
            isHighEffort: true,
            recoveryAlternative: 'Peregangan Ringan 10 Menit',
          ),
        ],
        recovery: <String>{'2026-11-24'},
      );
      final tuesday = p.firstWhere((r) => r.when.weekday == DateTime.tuesday);
      final thursday = p.firstWhere((r) => r.when.weekday == DateTime.thursday);
      expect(tuesday.body, startsWith('Recovery Mode Aktif:'));
      expect(
        thursday.body,
        'Lari 5km — Kerjakan sekarang, jaga ritme harianmu.',
      );
    });

    test('a light habit keeps the normal body on a recovery day', () {
      final p = plan(
        <HabitModel>[
          habit('a', reminderMinute: 10 * 60, days: <int>{DateTime.tuesday}),
        ],
        recovery: <String>{'2026-11-24'},
      );
      expect(
        p.first.body,
        'Lari 5km — Kerjakan sekarang, jaga ritme harianmu.',
      );
    });

    test('a high-effort habit without an alternative keeps the normal body',
        () {
      final p = plan(
        <HabitModel>[
          habit(
            'a',
            reminderMinute: 10 * 60,
            days: <int>{DateTime.tuesday},
            isHighEffort: true,
          ),
        ],
        recovery: <String>{'2026-11-24'},
      );
      expect(
        p.first.body,
        'Lari 5km — Kerjakan sekarang, jaga ritme harianmu.',
      );
    });
  });

  group('channel B — daily evaluation', () {
    test('fires daily at the evaluation minute with the spec title', () {
      final p = plan(<HabitModel>[], seed: 0);
      final evaluation = p.single;
      expect(evaluation.repeat, RepeatRule.daily);
      expect(evaluation.title, "Evaluasi Harian • 'Adatan");
      expect(evaluation.when.hour, 21);
      expect(evaluation.when.minute, 0);
    });

    test('a past evaluation time rolls to tomorrow', () {
      final late = DateTime(2026, 11, 24, 22);
      final p = planReminders(
        habits: <HabitModel>[],
        recoveryDays: <String>{},
        evaluationMinute: 21 * 60,
        now: late,
      );
      expect(p.single.when.day, 25);
      expect(p.single.when.hour, 21);
    });

    test('body is one of the five universal messages', () {
      for (var seed = 0; seed < 12; seed++) {
        final p = plan(<HabitModel>[], seed: seed);
        expect(AccountabilityQuotes.evaluationMessages, contains(p.single.body));
      }
    });

    test('the message varies across days', () {
      final bodies = <String>{
        for (var day = 0; day < 5; day++)
          plan(<HabitModel>[], seed: day).single.body,
      };
      expect(bodies, hasLength(5), reason: 'each of five seeds must differ');
    });

    test('all five messages are present verbatim and mention no institution',
        () {
      expect(AccountabilityQuotes.evaluationMessages, <String>[
        'Cek progres hari ini. Konsistensi kecil setiap hari jauh lebih kuat '
            'daripada niat besar yang cuma sesekali.',
        'Masih ada habit yang belum selesai hari ini. Luangkan beberapa menit '
            'sebelum menutup hari.',
        'Kalau energi lagi drop, aktifkan Recovery Mode dan jalankan versi '
            'ringannya. Jangan biarkan nol persen.',
        'Disiplin adalah mengerjakan apa yang sudah kamu jadwalkan, bahkan saat '
            'motivasi sedang turun.',
        'Pastikan seluruh checklist hari ini tercatat rapi sebelum istirahat.',
      ]);
      final joined = AccountabilityQuotes.evaluationMessages.join(' ');
      for (final banned in <String>[
        'STIN',
        'SEKDIN',
        'TARUNA',
        '2027',
        'peringkat',
      ]) {
        expect(joined.toUpperCase(), isNot(contains(banned.toUpperCase())));
      }
    });
  });

  group('plan integrity', () {
    test('every reminder id is unique', () {
      final p = plan(<HabitModel>[
        habit('a', reminderMinute: 360),
        habit('b', reminderMinute: 400),
        habit('c', reminderMinute: 440, days: <int>{1, 2, 3, 4, 5, 6, 7}),
      ]);
      final ids = p.map((r) => r.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('every planned time is in the future', () {
      final p = plan(<HabitModel>[
        habit('a', reminderMinute: 360),
        habit('b', reminderMinute: 1439),
      ]);
      for (final r in p) {
        expect(r.when.isAfter(now), isTrue, reason: '${r.body} at ${r.when}');
      }
    });

    test('empty input still leaves the evaluation scheduled', () {
      final p = plan(<HabitModel>[]);
      expect(p, hasLength(1));
      expect(p.single.repeat, RepeatRule.daily);
    });
  });
}
