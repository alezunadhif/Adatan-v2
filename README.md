# 'Adatan v2

**Zero-Telemetry, Local-First Adaptive Habit Engine.**

Aplikasi Android (Flutter/Dart 3) untuk melacak habit dan disiplin harian: jadwal per hari,
mode pemulihan anti-burnout, countdown target yang bisa diatur sendiri, dan backup lokal
terenkripsi. **Tanpa akun, tanpa server, tanpa sinkronisasi, tanpa telemetri.**

Seluruh antarmuka berbahasa Indonesia; nama variabel, kelas, dan file berbahasa Inggris.

Tiga pertanyaan yang dijawab dalam hitungan detik:

1. berapa hari lagi menuju target saya, dan seberapa jauh progres hari ini?
2. apa persisnya yang dijadwalkan hari ini, dan sudah selesai atau belum?
3. apakah beberapa minggu terakhir benar-benar terbentuk, atau cuma terasa sibuk?

## Prinsip desain

- **Database kosong sejak awal.** Instalasi baru berisi **0 habit** dan menampilkan empty
  state yang interaktif; tidak ada protokol bawaan, tidak ada data pribadi yang tertanam.
  Tersedia tiga paket template netral yang bisa dimuat dengan sekali tap.
- **Offline penuh.** Satu-satunya jalur keluar data adalah share sheet yang dipicu
  pengguna sendiri (export backup).
- **Strict light mode.** Latar `#F8FAFC`, kartu `#FFFFFF` dengan garis `1px` `#E2E8F0`,
  elevasi `0`, radius `12px`. Tidak ada varian gelap.
- **Tanpa code generation.** Tidak ada `build_runner`, `freezed`, `json_serializable`,
  atau `isar`. Model adalah Dart biasa dengan `toMap()`/`fromMap()` manual.

## Fitur

### Today - command center

- **Navigasi tanggal** `< >` dengan pil **Hari Ini**. Hari lampau bisa diedit penuh
  (centang, batal, catatan); hanya hari depan yang dikunci.
- **Countdown target** yang bisa dinamai sendiri (mis. "Half Marathon") beserta tanggalnya,
  atau disembunyikan; tanpa target, kartu menulis "Set Target Utama". Ikon pensil di kartu
  membuka `MilestoneEditSheet` (nama, tanggal, visibilitas) tanpa lewat Settings, dan
  mematikan visibilitas menyisakan kartu progres harian yang bersih.
- **Progres harian** `selesai / total` beserta persentasenya, dengan band konsistensi:

  | Kesiapan | Band | Arti |
  |---|---|---|
  | ≥ 80% | Optimal | aktif prima |
  | 40–79% | Recovery | adaptif |
  | < 40% | Rest | istirahat |
  | tanpa habit terjadwal | — | tanpa data, bukan 0% |

- **Ledger habit** dikelompokkan `PAGI`, `SIANG / SORE`, `MALAM`. Tiap kartu: checkbox
  `26px` di dalam target sentuh `48px` dengan `HapticFeedback.lightImpact()` saat dicentang,
  judul habit, pratinjau catatan miring, badge jam `HH:mm`, dan tombol catatan. Tekan lama
  untuk menyunting atau menghapus definisi habit.
- **Recovery Mode** (per hari, pil di app bar): habit intensitas tinggi mendapat kartu
  bergaris `1px` `#D97706` dengan latar `#FFFBEB` dan baris
  `Mode Pemulihan: <alternatif>` (fallback `50% Intensitas / Versi Ringan`).
  Mengaktifkannya tidak menghapus centang yang sudah ada.
- **Empty state** untuk instalasi baru, dengan CTA membuat habit pertama.

### History - riwayat & konsistensi

- Tiga kartu ringkasan bulan: **Current Streak**, **Konsistensi**, **Hari Aktif**.
- **Heatmap** urutan Senin-pertama, satu titik status per hari: **hijau** `#059669`
  (80–100%), **kuning** `#D97706` (40–79%), **abu** `#94A3B8` (< 40%, netral — bukan
  alarm merah). Hari tanpa habit terjadwal dan hari setelah hari ini tidak menampilkan
  titik sama sekali. Sel hari depan inert; menekan sel memilih hari itu dan membuka Today.
- **Insight titik rawan**: agregasi SQLite per hari dalam seminggu — `Titik Rawan: Hari
  Jumat memiliki tingkat konsistensi terendah (54%).` atau `Konsistensi merata di semua
  hari.` bila datanya belum cukup.
- **Panel detail** hari terpilih: habit terjadwal, status recovery, dan catatannya.
- **Export CSV** riwayat bulanan lewat share sheet.

### Settings

Target & countdown utama, Jam Evaluasi Malam, status izin notifikasi, jumlah habit,
lokasi database SQLite, dan reset data.

**Kelola Daftar Habit** membuka `ManageHabitsScreen`: sunting definisi, **jeda** habit
(sakelar aktif — riwayat tetap utuh, hanya hilang dari checklist harian), atau hapus
definisi beserta riwayatnya.

Backup: export **plain JSON**, export **AES-256 terenkripsi** dengan sandi pengguna
(PBKDF2-HMAC-SHA256 → AES-256-CBC + MAC), serta import keduanya di dalam satu transaksi
SQLite. Import menerima JSON mentah maupun muatan `.adatan.enc` yang didekripsi dengan
sandi yang dimasukkan.

## Notifikasi lokal

`flutter_local_notifications` — bukan push/FCM. Timezone dipaku ke `Asia/Jakarta`.

| | Channel A | Channel B |
|---|---|---|
| Nama | `Pengingat Habit` | `Evaluasi Harian` |
| Id | `habit_reminders` | `daily_evaluation` |
| Jadwal | satu repeat mingguan per (habit, hari aktif) | harian pada jam evaluasi (default 21:00) |
| Judul | `Waktunya Eksekusi • 'Adatan` | `Evaluasi Harian • 'Adatan` |
| Body | `[habit] — Kerjakan sekarang, jaga ritme harianmu.` | satu dari lima pesan akuntabilitas universal |

Body pengingat habit ditentukan **per kemunculan**: bila kemunculan berikutnya jatuh pada
hari Recovery Mode dan habit itu intensitas tinggi, body menjadi
`Recovery Mode Aktif: [alternatif] (atau versi ringan 50%).`

Perilaku penting:

- **Izin diminta saat startup** setelah frame pertama: `requestNotificationsPermission()`
  (Android 13+) dan `requestExactAlarmsPermission()` (Android 12+), lalu diperiksa ulang
  tiap aplikasi dibuka.
- **Exact alarm ditolak ≠ reminder hilang.** Penjadwalan jatuh ke `inexactAllowWhileIdle`;
  reminder tetap datang, hanya bisa telat. Mode efektifnya tampil di Settings.
- **Satu reminder gagal tidak membatalkan sisanya**, dan kegagalannya di-log.
- **Ikon status-bar** `@drawable/ic_stat_adatan` dipaku oleh
  `android/app/src/main/res/raw/keep.xml`; tanpa itu resource shrinker menghapusnya di
  build release dan `initialize()` melempar `invalid_icon`. Ada fallback ke
  `@mipmap/ic_launcher`.
- Platform selain Android memakai `NoopNotificationService`.

## Arsitektur & tumpukan

| Lapisan | Pilihan |
|---|---|
| Framework | Flutter 3.50.1 (stable), Dart 3 |
| UI | `package:material_ui` |
| Desain | token di `lib/core/theme/app_theme.dart` + palet di `app_colors.dart` |
| State | Riverpod 3 (`flutter_riverpod`) |
| Persistensi | SQLite via `sqflite`, file `adatan_v2.db` |
| Notifikasi | `flutter_local_notifications` + `timezone` |
| Backup | `encrypt` + `crypto` (PBKDF2 + AES-256), `share_plus` |

Alur data satu arah:

```
Widget  →  Provider turunan  →  HabitActions  →  DatabaseHelper  →  SQLite
                  ↑                                    │
                  └────────── dataRevisionProvider ────┘
```

Kontrak yang perlu dipahami sebelum mengubahnya:

- **Baca dan mutasi sinkron.** Sumber kebenaran adalah `DatabaseSnapshot` di memori; tap
  checkbox tidak pernah menunggu disk.
- **Durabilitas di-queue.** Tiap mutasi memperbarui snapshot lalu menambahkan SQL-nya ke
  rantai tulis berurutan; `flush()` menunggu antrean.
- **Kegagalan tulis tidak menjatuhkan sesi** — snapshot tetap otoritatif, kegagalannya
  di-log.
- **Setelan ikut ter-backup.** Target, jam evaluasi, dan visibilitas kartu disimpan di tabel
  `meta`, sehingga backup JSON/enkripsi memuatnya bersama habit dan riwayat.
- **Habit adalah definisi berulang tanpa `created_at`.** Menambah habit hari ini ikut
  mengubah total hari lampau; itu disengaja supaya hari lampau selalu bisa dicatat ulang.
- Widget test memakai `DatabaseHelper.memory()` karena isolate sqflite tidak pernah selesai
  di dalam zona fake-async `flutter_test`.

Skema SQLite (dibuat kosong, tanpa seed) ada di `lib/core/database/database_helper.dart`:
`habits`, `habit_logs` (PK gabungan `habit_id` + `day`, FK cascade, index `day`),
`day_state` (flag recovery per hari), dan `meta` (target + jam evaluasi).

## Struktur proyek

```
lib/
  main.dart                        entrypoint: buka database, jalankan app
  app.dart                         ProviderScope, tema, bootstrap notifikasi
  core/
    constants/app_colors.dart      palet PRD (#F8FAFC, #FFFFFF, #059669, #D97706, #DC2626)
    constants/accountability_quotes.dart  seluruh teks notifikasi + 5 pesan evaluasi
    constants/default_templates.dart      3 paket template netral (opsional)
    theme/app_theme.dart           token warna, radius, spacing, TextTheme, ThemeData
    formatting.dart                tanggal & durasi bahasa Indonesia tanpa intl
    database/database_helper.dart  skema, snapshot, mutasi, agregasi, backup/import
    services/encryption_service.dart  PBKDF2-HMAC-SHA256 + AES-256-CBC + MAC
    services/notification_service.dart  batas plugin, izin, fallback exact→inexact
    services/reminder_schedule.dart     perencana jadwal murni (mudah diuji)
    services/notification_sync.dart     resync saat startup / data berubah / app resume
    services/export_service.dart        tulis berkas + share sheet
  models/                          HabitModel, HabitLogModel, HabitDraft, DailyHabitItem,
                                   DaySnapshot, ReadinessBand, WeekdayStat
  providers/
    settings_provider.dart         target, jam evaluasi, backup JSON & AES-256, notifikasi
    habit_provider.dart            repository, hari terpilih, DayView, aksi tulis, rencana alarm
    history_provider.dart          agregat bulan, detail hari, insight hari terlemah
  screens/
    main_navigation.dart           shell 3 tab + bottom bar
    home_screen.dart               command center (Today)
    history_screen.dart            ringkasan bulan, insight, kalender, detail hari
    settings_screen.dart           target, notifikasi, backup, data
    manage_habits_screen.dart      kelola/sunting/jeda/hapus habit
  widgets/
    adatan_card.dart               kartu, MicroLabel, StatusChip, ProgressTrack, MetricTile
    adatan_app_bar.dart            top bar minimal (slot trailing + baris bawah)
    date_navigator_bar.dart        `< Selasa, 24 Nov >` + pil `Hari Ini`
    hero_milestone_card.dart       kartu target + progres harian
    milestone_edit_sheet.dart      editor target (nama, tanggal, visibilitas)
    empty_habits_state.dart        empty state instalasi baru + 2 CTA
    template_picker_sheet.dart     pemilih 3 paket template
    habit_tile.dart                kartu habit (checkbox, catatan, badge jam, recovery)
    habit_checkbox.dart            checkbox 26px + haptic
    habit_ledger.dart              blok waktu, banner hari lampau, FAB, "tidak ada jadwal"
    habit_actions_sheet.dart       aksi tekan-lama (sunting/hapus)
    habit_manage_tile.dart         baris ManageHabitsScreen
    note_bottom_sheet.dart         catatan harian
    add_edit_habit_sheet.dart      form habit (jadwal, hari, intensitas, pengingat)
    heatmap.dart                   sel + legenda + header hari
    history_month_switcher.dart    `< November 2026 >`
    history_summary_row.dart       3 kartu metrik bulan
    history_calendar_grid.dart     grid kalender bulan
    weekday_insight_card.dart      insight titik rawan + bar per hari
    day_detail_panel.dart          panel detail hari terpilih (read-only)
    month_export_row.dart          export CSV bulanan
    recovery_switch.dart           pil Recovery Mode di app bar
    settings_body.dart             isi halaman Settings
    settings_tiles.dart            SettingsSection/SettingsRow/SettingsValue
    backup_restore_sheet.dart      dialog sandi export + sheet import
test/                              7 berkas
android/                           manifest, res/raw/keep.xml, gradle pin
assets/                            logo + Plus Jakarta Sans 400–800
tool/prepare_branding_assets.py    generator aset dari master logo
```

## Tangkapan layar

_Tempat untuk tangkapan layar tiga tab (Today, History, Settings) dan satu empty state._

```
docs/screenshots/today.png      — command center: target, progres, ledger blok waktu
docs/screenshots/history.png    — ringkasan bulan, insight titik rawan, kalender
docs/screenshots/settings.png   — target, notifikasi, backup & restore
docs/screenshots/empty.png      — empty state instalasi baru + 2 CTA
```

Belum ada berkas gambar di repo ini: `docs/screenshots/` sengaja kosong sampai
tangkapan diambil dari perangkat sungguhan.

## Memulai

Prasyarat: Flutter 3.50+, Android SDK dengan **platform 37**, dan **JDK 21**.

`JAVA_HOME` harus **dikosongkan** saat menjalankan perintah Flutter. Host hanya punya JRE
(Java 25) tanpa `javac`, sehingga Gradle tidak bisa memakainya sebagai compiler toolchain;
`android/gradle.properties` sudah memaku `org.gradle.java.home` ke JDK 21 lokal.

```sh
flutter pub get

env -u JAVA_HOME flutter analyze     # harus "No issues found!"
env -u JAVA_HOME flutter test         # harus "All tests passed!"
env -u JAVA_HOME flutter run -d <device>
```

## Build & pasang

```sh
env -u JAVA_HOME flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

APK hasil build ada di `build/app/outputs/flutter-apk/`.

`'Adatan v2` memakai `applicationId` sendiri — `com.alezunadhif.adatan_v2` — dengan
label launcher `'Adatan v2`, sehingga bisa dipasang **berdampingan** dengan v1
(`com.example.flutter_application_adatan`) tanpa saling menimpa. Konsekuensinya data v2
berada di direktori aplikasi yang berbeda dari v1; `namespace` Kotlin sengaja tidak
diubah agar `MainActivity.kt` tetap valid.

## Pengujian

```sh
env -u JAVA_HOME flutter test
```

| Berkas | Cakupan |
|---|---|
| `adatan_store_test.dart` | SQLite nyata: database kosong tanpa seed, template, mutasi, jeda habit, cascade, durability lintas buka-tutup, agregat bulan, statistik hari, backup/import |
| `encryption_service_test.dart` | vektor PBKDF2-HMAC-SHA256, round-trip envelope, sandi salah, ciphertext/MAC yang dirusak |
| `settings_backup_test.dart` | jalur provider: export JSON & AES-256 lalu import ulang, sandi salah ditolak tanpa menulis apa pun |
| `reminder_schedule_test.dart` | perencana jadwal murni: judul/body verbatim, hari & jam, substitusi recovery per kemunculan, rotasi pesan evaluasi |
| `notification_service_test.dart` | method channel plugin di-mock: channel dibuat, izin diminta, `cancelAll` sebelum reschedule, fallback exact→inexact |
| `selected_day_test.dart` | hanya hari depan yang diblokir: clamp, tanpa overshoot |
| `history_insight_test.dart` | insight hari terlemah: denominator slot, ambang data minimum |
| `widget_test.dart` | alur layar: empty state + CTA template, ledger, centang, recovery, milestone & sembunyikan, jeda habit, heatmap, header minimal |

Batasan yang jujur: test mem-*mock* channel notifikasi dan **tidak** menguji OS. Perilaku
alarm sesungguhnya hanya bisa diverifikasi di perangkat.

## Jebakan yang sudah pernah menggigit

- **`compileSdk = 37` dan core library desugaring wajib.** Keduanya diminta
  `flutter_local_notifications` 23; default `compileSdk` Flutter masih 36.
- **Jangan menghapus `res/raw/keep.xml`** — lihat bagian Notifikasi di atas.
- **Tanggal dan angka tabular.** Semua readout memakai `FontFeature.tabularFigures()`.

