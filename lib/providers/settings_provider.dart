import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/formatting.dart';
import '../core/services/encryption_service.dart';
import '../core/services/notification_service.dart';
import 'habit_provider.dart';

/// User-editable settings, derived from the database snapshot.
///
/// Milestone configuration and the evening evaluation time live in the SQLite
/// `meta` table rather than a second preferences store, so a plain-JSON or
/// AES-256 backup round-trips them with the habits.
class AppSettings {
  const AppSettings({
    required this.milestoneTitle,
    required this.milestoneDate,
    required this.showMilestone,
    required this.eveningReminderMinute,
  });

  final String? milestoneTitle;
  final DateTime? milestoneDate;
  final bool showMilestone;

  /// Minute of day for the nightly accountability notification (default 21:00).
  final int eveningReminderMinute;

  /// A milestone is only usable with both a title and a target date.
  bool get hasMilestone => milestoneTitle != null && milestoneDate != null;

  /// Days from [day] to the target date, or null when unconfigured.
  int? daysRemainingFrom(DateTime day) =>
      milestoneDate == null ? null : Fmt.daysUntil(day, milestoneDate!);

  /// `21:00`.
  String get eveningReminderLabel =>
      Fmt.hhmm(eveningReminderMinute ~/ 60, eveningReminderMinute % 60);
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  final EncryptionService _encryption = const EncryptionService();

  @override
  AppSettings build() {
    ref.watch(dataRevisionProvider);
    final snapshot = ref.watch(repositoryProvider).snapshot;
    return AppSettings(
      milestoneTitle: snapshot.milestoneTitle,
      milestoneDate: snapshot.milestoneDate,
      showMilestone: snapshot.showMilestone,
      eveningReminderMinute: snapshot.evaluationMinute,
    );
  }

  // ---------------------------------------------------------- milestone
  /// Sets (or clears, when [title] is blank) the milestone name.
  void setMilestoneTitle(String? title) {
    ref.read(repositoryProvider).setMilestoneTitle(title);
    _bump();
  }

  /// Sets (or clears) the milestone target date.
  void setMilestoneDate(DateTime? date) {
    ref.read(repositoryProvider).setMilestoneDate(date);
    _bump();
  }

  /// Hides or shows the countdown card on the Today screen.
  void setShowMilestone(bool show) {
    ref.read(repositoryProvider).setShowMilestone(show);
    _bump();
  }

  // ------------------------------------------------- evening evaluation
  void setEveningReminderTime(int hour, int minute) {
    ref
        .read(repositoryProvider)
        .setEvaluationMinute(hour * 60 + minute);
    _bump();
  }

  // ------------------------------------------------------------- backups
  /// Raw JSON backup of everything the app stores.
  String exportPlainJson() => ref.read(repositoryProvider).exportBackupJson();

  /// `'Adatan` plain-JSON backup, AES-256 encrypted under [passphrase].
  String exportEncrypted(String passphrase) {
    if (passphrase.isEmpty) {
      throw const FormatException('Sandi tidak boleh kosong.');
    }
    return _encryption.encryptToEnvelope(exportPlainJson(), passphrase);
  }

  /// Replaces all local data from a plain-JSON backup.
  Future<void> importPlainJson(String content) async {
    final decoded = jsonDecode(content);
    if (decoded is! Map) {
      throw const FormatException('Backup bukan objek JSON.');
    }
    await _import(Map<String, Object?>.from(decoded));
  }

  /// Replaces all local data from an AES-256 `.adatan.enc` payload.
  Future<void> importEncrypted(String payload, String passphrase) async {
    final plaintext = _encryption.decryptEnvelope(payload, passphrase);
    await importPlainJson(plaintext);
  }

  /// Encrypts a raw JSON string the user pasted, for the "already have a
  /// backup" path in Settings.
  String encryptExistingJson(String plainJson, String passphrase) {
    if (passphrase.isEmpty) {
      throw const FormatException('Sandi tidak boleh kosong.');
    }
    return _encryption.encryptToEnvelope(plainJson, passphrase);
  }

  Future<void> _import(Map<String, Object?> payload) async {
    await ref.read(repositoryProvider).importBackup(payload);
    _bump();
  }

  void _bump() => ref.read(dataRevisionProvider.notifier).bump();
}

/// Minute of day for the nightly evaluation reminder (default 21:00).
final eveningReminderMinuteProvider = Provider<int>((ref) {
  return ref.watch(settingsProvider).eveningReminderMinute;
});

/// Local-notification gateway. Defaults to the no-op so widget tests never
/// touch platform channels; `main` overrides it with the real service.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => const NoopNotificationService(),
);

/// Live notification-permission status, published by `NotificationSync` after
/// the startup permission round and after every schedule write. Kept in a
/// provider so the Settings row updates the moment the answer is known instead
/// of showing whatever was cached when the tab was first built.
final notificationStatusProvider =
    NotifierProvider<NotificationStatus, NotificationPermissionStatus?>(
      NotificationStatus.new,
    );

class NotificationStatus extends Notifier<NotificationPermissionStatus?> {
  @override
  NotificationPermissionStatus? build() => null;

  void report(NotificationPermissionStatus status) => state = status;
}
