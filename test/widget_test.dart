import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_application_adatan/app.dart';
import 'package:flutter_application_adatan/core/database/database_helper.dart';
import 'package:flutter_application_adatan/core/services/notification_service.dart';
import 'package:flutter_application_adatan/core/services/reminder_schedule.dart';
import 'package:flutter_application_adatan/core/theme/app_theme.dart';
import 'package:flutter_application_adatan/models/habit_model.dart';
import 'package:flutter_application_adatan/screens/settings_screen.dart';
import 'package:flutter_application_adatan/widgets/adatan_app_bar.dart';
import 'package:flutter_application_adatan/widgets/habit_checkbox.dart';
import 'package:flutter_application_adatan/widgets/heatmap.dart';
import 'package:material_ui/material_ui.dart'
    show AssetImage, IconButton, IconData, Icons, Image, Switch;
import 'package:flutter/widgets.dart'
    show EditableText, Scrollable, Size, ValueKey;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the phone: notifications allowed, exact alarms refused — the
/// state a Galaxy S21 FE is in until the user finds the "Alarms & reminders"
/// toggle, where the plugin rejects every exact write.
class _DegradedAlarmsService implements NotificationService {
  const _DegradedAlarmsService();

  @override
  AlarmScheduleMode get alarmMode => AlarmScheduleMode.inexact;

  @override
  Future<NotificationPermissionStatus> initialize() async =>
      const NotificationPermissionStatus(
        notificationsGranted: true,
        exactAlarmsGranted: false,
        alarmMode: AlarmScheduleMode.inexact,
      );

  @override
  Future<void> applySchedule(List<PlannedReminder> plan) async {}

  @override
  Future<bool> isScheduled(int id) async => false;

  @override
  Future<bool> sendTestNotification() async => false;
}

/// Loads the bundled Plus Jakarta Sans files.
///
/// Without them the test renders with the 1em-wide test font, which wraps far
/// earlier than the real typeface, so any measurement made at phone width would
/// be meaningless.
Future<void> loadAdatanFont() async {
  final loader = FontLoader(AppTheme.fontFamily);
  for (final weight in <String>['400', '600', '700']) {
    final bytes = File(
      'assets/fonts/PlusJakartaSans-$weight.ttf',
    ).readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// The app ships ZERO seeded habits, so every test supplies its own neutral
/// fixture: four habits across the three time blocks, one of them high effort.
const Set<int> _everyDay = <int>{1, 2, 3, 4, 5, 6, 7};

List<HabitModel> testHabits() => const <HabitModel>[
  HabitModel(
    id: 'h_walk',
    title: 'Jalan Kaki 30 Menit',
    block: TimeBlock.pagi,
    hour: 6,
    minute: 0,
    days: _everyDay,
  ),
  HabitModel(
    id: 'h_read',
    title: 'Baca 20 Halaman',
    block: TimeBlock.pagi,
    hour: 7,
    minute: 30,
    days: _everyDay,
  ),
  HabitModel(
    id: 'h_strength',
    title: 'Latihan Beban 25 Menit',
    block: TimeBlock.siangSore,
    hour: 17,
    minute: 0,
    days: _everyDay,
    isHighEffort: true,
    recoveryAlternative: 'Peregangan Ringan 10 Menit',
  ),
  HabitModel(
    id: 'h_journal',
    title: 'Jurnal 5 Menit',
    block: TimeBlock.malam,
    hour: 21,
    minute: 30,
    days: _everyDay,
  ),
];

void main() {
  // Loaded before any test pumps a frame: the engine's "fonts changed"
  // notification schedules a relayout frame, which a test must consume.
  setUpAll(loadAdatanFont);

  // Widget tests must not touch sqflite: its background isolate never
  // completes inside flutter_test's fake-async zone.
  DatabaseHelper freshRepo({bool withHabits = true}) => DatabaseHelper.memory(
    today: DateTime(2026, 11, 24),
    habits: withHabits ? testHabits() : <HabitModel>[],
  );

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh install shows the onboarding card, not a ledger', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo(withHabits: false);
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Mulai dari nol'), findsOneWidget);
    expect(find.text('Buat Habit Pertama'), findsOneWidget);
    expect(find.text('Muat Template Cepat'), findsOneWidget);
    expect(repo.snapshot.habits, isEmpty);

    // The FAB opens the add-habit sheet.
    await tester.tap(find.text('Habit'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Kebiasaan Baru'), findsOneWidget);
  });

  testWidgets('the empty-state template CTA loads a neutral pack', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo(withHabits: false);
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muat Template Cepat'));
    await tester.pumpAndSettle();
    expect(find.text('Deep Work & Belajar'), findsOneWidget);
    expect(find.text('Basic Fitness & Kesehatan'), findsOneWidget);
    expect(find.text('Rutinitas Harian Dasar'), findsOneWidget);

    await tester.tap(find.text('Basic Fitness & Kesehatan'));
    await tester.pumpAndSettle();

    expect(repo.snapshot.habits, hasLength(4));
    expect(
      repo.snapshot.habits.map((habit) => habit.title),
      contains('Jalan Kaki 30 Menit'),
    );
    // The ledger replaces the onboarding card immediately.
    expect(find.text('Mulai dari nol'), findsNothing);
    expect(find.text('Jalan Kaki 30 Menit'), findsOneWidget);
  });

  testWidgets('Today renders the ledger and logs a habit', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Jalan Kaki 30 Menit'), findsOneWidget);
    expect(find.text('PAGI'), findsOneWidget);

    // No milestone is configured out of the box.
    expect(find.text('TARGET UTAMA'), findsOneWidget);
    expect(find.text('Set Target Utama'), findsOneWidget);
    expect(find.text('Tentukan nama dan tanggal targetmu'), findsOneWidget);
    expect(find.text('0 / 4 Selesai'), findsOneWidget);
    expect(find.text('(0%)'), findsOneWidget);

    await tester.tap(find.byType(HabitCheckbox).first);
    await tester.pumpAndSettle();

    expect(repo.isDone('h_walk', DateTime(2026, 11, 24)), isTrue);
    expect(find.text('1 / 4 Selesai'), findsOneWidget);
    expect(find.text('(25%)'), findsOneWidget);

    // Later blocks live below the fold.
    await tester.scrollUntilVisible(
      find.text('MALAM'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('MALAM'), findsOneWidget);
  });

  testWidgets('the milestone can be named, then hidden', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Sunting target & countdown'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'Half Marathon');
    await tester.tap(find.text('Simpan Target'));
    await tester.pumpAndSettle();

    expect(repo.snapshot.milestoneTitle, 'Half Marathon');
    expect(find.text('Half Marathon'), findsOneWidget);

    // Hiding the countdown leaves a clean daily progress card behind.
    await openTab(tester, 'Settings');
    await tester.tap(find.text('Kartu target di Home'));
    await tester.pumpAndSettle();
    expect(repo.snapshot.showMilestone, isFalse);

    await openTab(tester, 'Today');
    expect(find.text('Half Marathon'), findsNothing);
    expect(find.text('TARGET UTAMA'), findsNothing);
    expect(find.text('0 / 4 Selesai'), findsOneWidget);
  });

  testWidgets('tab bar switches to history and settings', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    await openTab(tester, 'History');
    expect(find.text('Riwayat & Konsistensi'), findsOneWidget);
    expect(find.text('TITIK RAWAN MINGGUAN'), findsOneWidget);
    expect(find.text('Konsistensi merata di semua hari.'), findsOneWidget);

    await openTab(tester, 'Settings');
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Kelola Daftar Habit'), findsOneWidget);

    // The backup rows sit below the fold on a phone-sized viewport.
    await tester.scrollUntilVisible(
      find.text('Export Encrypted Backup (AES-256)'),
      200,
      scrollable: find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Export Plain JSON'), findsOneWidget);
    expect(find.text('Import Backup'), findsOneWidget);
  });

  testWidgets('pausing a habit from Manage keeps its history', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    await openTab(tester, 'Settings');
    await tester.tap(find.text('Kelola Daftar Habit'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Daftar Habit'), findsWidgets);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(repo.snapshot.habits.first.isActive, isFalse);

    // A paused habit disappears from the daily checklist.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openTab(tester, 'Today');
    expect(find.text('Jalan Kaki 30 Menit'), findsNothing);
    expect(find.text('0 / 3 Selesai'), findsOneWidget);
  });

  testWidgets('top app bar stays minimal on every tab', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    // Everything below is scoped to the app bar: content icons elsewhere are
    // legitimate, so a whole-tree check would be wrong.
    Finder inBar(Finder matching) => find.descendant(
      of: find.byType(AdatanAppBar),
      matching: matching,
    );

    void expectMinimalBar() {
      // No notification or profile actions: the app has a single user and the
      // bar would otherwise carry dead controls.
      for (final icon in <IconData>[
        Icons.notifications,
        Icons.notifications_none,
        Icons.person,
        Icons.account_circle,
      ]) {
        expect(inBar(find.byIcon(icon)), findsNothing, reason: '$icon in bar');
      }
      // The brand mark on the left is the Adatan logo asset.
      expect(
        inBar(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName == AppTheme.logoAsset,
          ),
        ),
        findsOneWidget,
      );
    }

    expectMinimalBar();
    for (final tab in <String>['History', 'Settings']) {
      await openTab(tester, tab);
      expectMinimalBar();
    }
  });

  testWidgets('tapping a heatmap day selects it', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    await openTab(tester, 'History');

    final cell = find.byKey(const ValueKey<String>('heat_2026-11-17'));
    await tester.ensureVisible(cell);
    await tester.pumpAndSettle();
    await tester.tap(cell);
    await tester.pumpAndSettle();

    // The shell returns to Today showing the selected day.
    expect(find.text('Selasa, 17 Nov'), findsOneWidget);
    expect(find.textContaining('Mengedit riwayat:'), findsOneWidget);
  });

  testWidgets('recovery mode adapts the high-effort card', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Recovery'));
    await tester.pumpAndSettle();

    expect(repo.snapshotFor(DateTime(2026, 11, 24)).recoveryActive, isTrue);

    // The adaptation is stated on the card; it lives in the SIANG / SORE block,
    // below the fold.
    await tester.scrollUntilVisible(
      find.text('Mode Pemulihan: Peregangan Ringan 10 Menit'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Mode Pemulihan: Peregangan Ringan 10 Menit'),
      findsOneWidget,
    );
  });

  testWidgets('settings notification section survives the S21 FE viewport', (
    WidgetTester tester,
  ) async {
    // Galaxy S21 FE: 1080x2340 physical at 2.625x → 411.4 x 891.4 logical dp.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = freshRepo();
    await tester.pumpWidget(
      AdatanApp(
        repository: repo,
        notificationService: const _DegradedAlarmsService(),
      ),
    );
    await tester.pumpAndSettle();

    await openTab(tester, 'Settings');

    final scrollable = find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Status izin notifikasi'),
      200,
      scrollable: scrollable,
    );

    expect(find.text('Status izin notifikasi'), findsOneWidget);
    expect(find.textContaining('Alarm tepat: ditolak'), findsOneWidget);
    // The degraded delivery mode is surfaced, not just the permission.
    expect(
      find.textContaining('Pengingat jalan: tidak tepat (bisa telat)'),
      findsOneWidget,
    );
    // And it must be readable: the row clips at two lines, so a first line that
    // wrapped would silently swallow the mode line.
    expect(
      tester
          .renderObject<RenderParagraph>(
            find.textContaining('Notifikasi: diizinkan'),
          )
          .didExceedMaxLines,
      isFalse,
      reason: 'the status row must not truncate the delivery mode',
    );
    await tester.scrollUntilVisible(
      find.text('Baterai Samsung (One UI)'),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Baterai Samsung (One UI)'), findsOneWidget);
    // A RenderFlex overflow would have been recorded as an exception.
    expect(tester.takeException(), isNull);
  });

  testWidgets('add habit sheet validates and inserts', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    final before = repo.snapshot.habits.length;
    await tester.tap(find.text('Habit'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Kebiasaan Baru'), findsOneWidget);
    expect(find.text('Habit Intensitas Tinggi / Berat'), findsWidgets);

    // Empty name is rejected.
    await tester.tap(find.text('Simpan Habit'));
    await tester.pumpAndSettle();
    expect(find.text('Nama habit wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).first, 'Sprint 100m');
    await tester.tap(find.text('Simpan Habit'));
    await tester.pumpAndSettle();

    expect(repo.snapshot.habits, hasLength(before + 1));
    expect(
      repo.snapshot.habits.any((h) => h.title == 'Sprint 100m'),
      isTrue,
    );
  });

  testWidgets('a past day accepts ticks and un-ticks for that day', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    final today = DateTime(2026, 11, 24);
    final yesterday = DateTime(2026, 11, 23);

    await tester.tap(find.byTooltip('Hari sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Senin, 23 Nov'), findsOneWidget);

    final habitId = repo.habitsFor(yesterday).first.id;

    await tester.tap(find.byType(HabitCheckbox).first);
    await tester.pumpAndSettle();
    expect(repo.isDone(habitId, yesterday), isTrue);
    expect(repo.snapshotFor(yesterday).done, 1);
    expect(repo.isDone(habitId, today), isFalse, reason: 'today untouched');

    await tester.tap(find.byType(HabitCheckbox).first);
    await tester.pumpAndSettle();
    expect(repo.isDone(habitId, yesterday), isFalse);
    expect(repo.snapshot.logs, isEmpty, reason: 'untick leaves no log row');
  });

  testWidgets('a past day accepts a note for that day', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    final today = DateTime(2026, 11, 24);
    final yesterday = DateTime(2026, 11, 23);

    await tester.tap(find.byTooltip('Hari sebelumnya'));
    await tester.pumpAndSettle();
    final habitId = repo.habitsFor(yesterday).first.id;

    await tester.tap(find.byTooltip('Tambah catatan').first);
    await tester.pumpAndSettle();
    expect(find.text('Catatan Latihan'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).first, 'Pace 5:45');
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();

    expect(repo.snapshot.noteFor(habitId, yesterday), 'Pace 5:45');
    expect(repo.snapshot.noteFor(habitId, today), isNull);
  });

  testWidgets('the date navigator stops at today', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    IconButton nextArrow() => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Hari berikutnya'),
        matching: find.byType(IconButton),
      ),
    );

    expect(find.text('Selasa, 24 Nov'), findsOneWidget);
    expect(nextArrow().onPressed, isNull, reason: 'today is the last day');

    await tester.tap(find.byTooltip('Hari sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Senin, 23 Nov'), findsOneWidget);
    expect(nextArrow().onPressed, isNotNull, reason: 'a past day may move on');

    await tester.tap(find.byTooltip('Hari berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Selasa, 24 Nov'), findsOneWidget);
    expect(nextArrow().onPressed, isNull, reason: 'no overshoot past today');
    expect(repo.snapshot.logs, isEmpty);
  });

  testWidgets('a future heatmap day cannot be selected', (
    WidgetTester tester,
  ) async {
    final repo = freshRepo();
    await tester.pumpWidget(AdatanApp(repository: repo));
    await tester.pumpAndSettle();

    await openTab(tester, 'History');
    expect(find.text('Riwayat & Konsistensi'), findsOneWidget);

    HeatmapCell cell(String day) => tester.widget<HeatmapCell>(
      find.byKey(ValueKey<String>('heat_$day')),
    );

    expect(cell('2026-11-24').selected, isTrue, reason: 'today is selected');

    final future = find.byKey(const ValueKey<String>('heat_2026-11-25'));
    await tester.ensureVisible(future);
    await tester.pumpAndSettle();
    await tester.tap(future, warnIfMissed: false);
    await tester.pumpAndSettle();

    // The cells are still built, so the shell never left History: the inert
    // future cell did not open (and could not select) a future day.
    expect(cell('2026-11-25').selected, isFalse);
    expect(cell('2026-11-24').selected, isTrue);
    expect(repo.isDone('h_walk', DateTime(2026, 11, 25)), isFalse);
  });
}
