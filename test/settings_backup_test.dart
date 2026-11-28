import 'package:flutter_application_adatan/core/database/database_helper.dart';
import 'package:flutter_application_adatan/models/habit_model.dart';
import 'package:flutter_application_adatan/providers/habit_provider.dart';
import 'package:flutter_application_adatan/providers/settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// One neutral habit; the app ships zero seeded habits by design.
const HabitModel _walk = HabitModel(
  id: 'h_walk',
  title: 'Jalan Kaki 30 Menit',
  block: TimeBlock.pagi,
  hour: 6,
  minute: 0,
  days: <int>{1, 2, 3, 4, 5, 6, 7},
);

/// The Settings backup path: plain JSON and AES-256 both round-trip through the
/// provider, and a wrong passphrase is refused rather than silently restoring
/// nothing.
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

  Future<DatabaseHelper> seededRepo() async {
    final repo = await DatabaseHelper.openInMemory(today: today);
    repo.addHabit(_walk);
    return repo;
  }

  test('plain JSON export re-imports into another database', () async {
    final source = await seededRepo();
    addTearDown(source.close);
    source.setMilestoneTitle('Half Marathon');
    source.setMilestoneDate(DateTime(2027, 5, 1));

    final json = container(source).read(settingsProvider.notifier)
        .exportPlainJson();

    final target = await DatabaseHelper.openInMemory(today: today);
    addTearDown(target.close);
    final targetContainer = container(target);
    await targetContainer.read(settingsProvider.notifier).importPlainJson(json);

    final snapshot = target.snapshot;
    expect(snapshot.habits, hasLength(1));
    expect(snapshot.habits.first.title, 'Jalan Kaki 30 Menit');
    expect(snapshot.milestoneTitle, 'Half Marathon');
    expect(snapshot.milestoneDate, DateTime(2027, 5, 1));
    // The settings provider reflects the imported values immediately.
    expect(targetContainer.read(settingsProvider).milestoneTitle, 'Half Marathon');
  });

  test('an AES-256 export re-imports with the same passphrase', () async {
    final source = await seededRepo();
    addTearDown(source.close);
    final envelope = container(
      source,
    ).read(settingsProvider.notifier).exportEncrypted('sandi-yang-kuat');

    final target = await DatabaseHelper.openInMemory(today: today);
    addTearDown(target.close);
    await container(target)
        .read(settingsProvider.notifier)
        .importEncrypted(envelope, 'sandi-yang-kuat');

    expect(target.snapshot.habits, hasLength(1));
    expect(target.snapshot.habits.first.title, 'Jalan Kaki 30 Menit');
  });

  test('a wrong passphrase fails instead of restoring nothing', () async {
    final source = await seededRepo();
    addTearDown(source.close);
    final envelope = container(
      source,
    ).read(settingsProvider.notifier).exportEncrypted('sandi-yang-kuat');

    final target = await DatabaseHelper.openInMemory(today: today);
    addTearDown(target.close);
    final targetContainer = container(target);

    await expectLater(
      targetContainer
          .read(settingsProvider.notifier)
          .importEncrypted(envelope, 'sandi-yang-salah'),
      throwsA(isA<FormatException>()),
    );
    expect(target.snapshot.habits, isEmpty, reason: 'nothing was written');
  });

  test('a non-backup JSON payload is refused', () async {
    final repo = await seededRepo();
    addTearDown(repo.close);
    final notifier = container(repo).read(settingsProvider.notifier);

    expect(
      () => notifier.importPlainJson('{"format":"something-else"}'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => notifier.importPlainJson('not json at all'),
      throwsA(isA<Object>()),
    );
    expect(repo.snapshot.habits, hasLength(1));
  });

  test('an empty passphrase cannot produce an encrypted backup', () async {
    final repo = await seededRepo();
    addTearDown(repo.close);
    expect(
      () => container(repo).read(settingsProvider.notifier).exportEncrypted(''),
      throwsA(isA<FormatException>()),
    );
  });
}
