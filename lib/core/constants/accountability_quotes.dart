/// Universal notification and evaluation wording for `'Adatan v2`.
///
/// Every string here is deliberately generic: no institution, exam name,
/// ranking or personal routine is referenced anywhere. The v1 institutional
/// copy was replaced wholesale by the neutral accountability messages from
/// `PRD.md` §4.
abstract final class AccountabilityQuotes {
  /// Channel B bodies. One is picked per schedule sync, seeded by the date so
  /// the nudge rotates without stored state.
  static const List<String> evaluationMessages = <String>[
    'Cek progres hari ini. Konsistensi kecil setiap hari jauh lebih kuat '
        'daripada niat besar yang cuma sesekali.',
    'Masih ada habit yang belum selesai hari ini. Luangkan beberapa menit '
        'sebelum menutup hari.',
    'Kalau energi lagi drop, aktifkan Recovery Mode dan jalankan versi '
        'ringannya. Jangan biarkan nol persen.',
    'Disiplin adalah mengerjakan apa yang sudah kamu jadwalkan, bahkan saat '
        'motivasi sedang turun.',
    'Pastikan seluruh checklist hari ini tercatat rapi sebelum istirahat.',
  ];

  /// Deterministic pick so re-planning within a day keeps the same message.
  static String evaluationMessage(int seed) =>
      evaluationMessages[seed.abs() % evaluationMessages.length];
}

/// Channel ids, titles and bodies for both notification channels.
///
/// Kept as data so the exact strings from `PRD.md` §4 live in one place and can
/// be asserted in tests.
abstract final class NotificationCopy {
  // ------------------------------------------------------ Channel A: habit
  static const String habitChannelId = 'habit_reminders';
  static const String habitChannelName = 'Pengingat Habit';
  static const String habitChannelDescription =
      'Pengingat eksekusi habit harian sesuai jam dan hari yang dipilih.';

  /// The leading apostrophe is part of the brand name.
  static const String habitTitle = "Waktunya Eksekusi • 'Adatan";

  /// `[Judul Habit] — Kerjakan sekarang, jaga ritme harianmu.`
  static String habitBody(String habitTitle) =>
      '$habitTitle — Kerjakan sekarang, jaga ritme harianmu.';

  /// `Recovery Mode Aktif: [recovery_alternative] (atau versi ringan 50%).`
  static String habitRecoveryBody(String alternative) =>
      'Recovery Mode Aktif: $alternative (atau versi ringan 50%).';

  /// Shown when a high-effort habit has no recovery alternative configured.
  static const String recoveryAlternativeFallback =
      '50% Intensitas / Versi Ringan';

  // ---------------------------------------------- Channel B: daily review
  static const String evaluationChannelId = 'daily_evaluation';
  static const String evaluationChannelName = 'Evaluasi Harian';
  static const String evaluationChannelDescription =
      'Evaluasi malam: apa yang masih tersisa sebelum hari ditutup.';

  static const String evaluationTitle = "Evaluasi Harian • 'Adatan";

  // ------------------------------------------------------------ self-check
  static const String testTitle = "Tes Notifikasi • 'Adatan";
  static const String testBodyImmediate =
      'Popup, suara, dan getar berjalan normal. (instan)';
  static const String testBodyDelayed =
      'Notifikasi terjadwal juga berjalan. (delay 3 detik)';

  // --------------------------------------------------------- delivery mode
  /// Wording for the exact-alarm permission being granted.
  static const String scheduleModeExact = 'tepat waktu';

  /// Wording for the degraded state: Android refused `SCHEDULE_EXACT_ALARM`,
  /// so reminders still fire but can be late.
  static const String scheduleModeInexact = 'tidak tepat (bisa telat)';

  // -------------------------------------------- Samsung One UI battery note
  static const String oneUiBatteryTitle = 'Baterai Samsung (One UI)';

  /// Cheap, no-plugin pointer to the One UI setting that kills background
  /// alarms on battery-optimised apps, which is the number one reason a
  /// scheduled reminder never shows up on a Galaxy device.
  static const String oneUiBatteryBody =
      'One UI mematikan alarm aplikasi yang masuk daftar "Aplikasi tidur". '
      'Kalau pengingat meleset: Pengaturan → Baterai → Batas penggunaan latar '
      'belakang → keluarkan \'Adatan dari "Aplikasi tidur" dan "Aplikasi yang '
      'dibatasi", lalu pada Baterai → \'Adatan pilih "Tidak dibatasi".';
}
