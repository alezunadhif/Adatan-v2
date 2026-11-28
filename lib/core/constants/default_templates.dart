import '../../models/habit_model.dart';

/// A ready-made starter pack the user can load with one tap.
///
/// Templates exist so a fresh install (which starts with ZERO habits) can be
/// tried immediately. Nothing is ever inserted automatically.
class TemplatePack {
  const TemplatePack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.habits,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<HabitModel> habits;

  int get habitCount => habits.length;
}

/// The three neutral starter packs from `PRD.md` §3 (Screen 1, empty state).
///
/// Deliberately generic: no institution, exam, religious or personal routine
/// appears in any template — the v1 seed protocol was purged in favour of
/// these opt-in packs.
abstract final class DefaultTemplates {
  static const Set<int> _everyDay = <int>{1, 2, 3, 4, 5, 6, 7};
  static const Set<int> _weekdays = <int>{1, 2, 3, 4, 5};

  static const List<TemplatePack> packs = <TemplatePack>[
    TemplatePack(
      id: 'deep_work',
      title: 'Deep Work & Belajar',
      subtitle: 'Sesi fokus terstruktur untuk kerja atau belajar',
      habits: <HabitModel>[
        HabitModel(
          id: 'tpl_deep_work_session',
          title: 'Sesi Deep Work 90 Menit',
          block: TimeBlock.malam,
          hour: 20,
          minute: 0,
          days: _everyDay,
          reminderMinute: 20 * 60,
        ),
        HabitModel(
          id: 'tpl_deep_work_review',
          title: 'Review Catatan 30 Menit',
          block: TimeBlock.malam,
          hour: 21,
          minute: 0,
          days: _everyDay,
          reminderMinute: 21 * 60,
        ),
        HabitModel(
          id: 'tpl_deep_work_reading',
          title: 'Baca 20 Halaman',
          block: TimeBlock.siangSore,
          hour: 16,
          minute: 0,
          days: _weekdays,
          unitLabel: '20 halaman',
          reminderMinute: 16 * 60,
        ),
        HabitModel(
          id: 'tpl_deep_work_plan',
          title: 'Rencanakan Tugas Besok',
          block: TimeBlock.malam,
          hour: 22,
          minute: 0,
          days: _everyDay,
          unitLabel: '10 menit',
          reminderMinute: 22 * 60,
        ),
      ],
    ),
    TemplatePack(
      id: 'fitness',
      title: 'Basic Fitness & Kesehatan',
      subtitle: 'Gerak harian ringan dengan penyesuaian pemulihan',
      habits: <HabitModel>[
        HabitModel(
          id: 'tpl_fitness_walk',
          title: 'Jalan Kaki 30 Menit',
          block: TimeBlock.pagi,
          hour: 6,
          minute: 0,
          days: _everyDay,
          unitLabel: '30 menit',
          reminderMinute: 6 * 60,
        ),
        HabitModel(
          id: 'tpl_fitness_pushup',
          title: 'Push-up 3 Set',
          block: TimeBlock.pagi,
          hour: 7,
          minute: 0,
          days: _everyDay,
          unitLabel: '3 set',
          reminderMinute: 7 * 60,
        ),
        HabitModel(
          id: 'tpl_fitness_strength',
          title: 'Latihan Beban 25 Menit',
          block: TimeBlock.siangSore,
          hour: 17,
          minute: 0,
          days: <int>{1, 3, 5},
          isHighEffort: true,
          recoveryAlternative: 'Peregangan Ringan 10 Menit',
          unitLabel: '25 menit',
          reminderMinute: 17 * 60,
        ),
        HabitModel(
          id: 'tpl_fitness_sleep',
          title: 'Tidur 7-8 Jam',
          block: TimeBlock.malam,
          hour: 22,
          minute: 30,
          days: _everyDay,
          unitLabel: '8 jam',
          reminderMinute: 22 * 60 + 30,
        ),
      ],
    ),
    TemplatePack(
      id: 'daily_routine',
      title: 'Rutinitas Harian Dasar',
      subtitle: 'Ritme pagi sampai malam yang paling sederhana',
      habits: <HabitModel>[
        HabitModel(
          id: 'tpl_routine_wakeup',
          title: 'Rapikan Tempat Tidur',
          block: TimeBlock.pagi,
          hour: 5,
          minute: 30,
          days: _everyDay,
          reminderMinute: 5 * 60 + 30,
        ),
        HabitModel(
          id: 'tpl_routine_water',
          title: 'Minum Air 8 Gelas',
          block: TimeBlock.siangSore,
          hour: 14,
          minute: 0,
          days: _everyDay,
          unitLabel: '8 gelas',
          reminderMinute: 14 * 60,
        ),
        HabitModel(
          id: 'tpl_routine_journal',
          title: 'Jurnal 5 Menit',
          block: TimeBlock.malam,
          hour: 21,
          minute: 30,
          days: _everyDay,
          unitLabel: '5 menit',
          reminderMinute: 21 * 60 + 30,
        ),
        HabitModel(
          id: 'tpl_routine_review',
          title: 'Evaluasi Hari 5 Menit',
          block: TimeBlock.malam,
          hour: 22,
          minute: 0,
          days: _everyDay,
          unitLabel: '5 menit',
          reminderMinute: 22 * 60,
        ),
      ],
    ),
  ];

  /// Looks up a pack by [id]; null when unknown.
  static TemplatePack? byId(String id) {
    for (final pack in packs) {
      if (pack.id == id) return pack;
    }
    return null;
  }
}
