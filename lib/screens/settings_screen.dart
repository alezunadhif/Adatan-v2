import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/accountability_quotes.dart';
import '../core/services/export_service.dart';
import '../core/theme/app_theme.dart';
import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/adatan_app_bar.dart';
import '../widgets/backup_restore_sheet.dart';
import '../widgets/milestone_edit_sheet.dart';
import '../widgets/settings_body.dart';
import '../widgets/settings_tiles.dart';
import 'manage_habits_screen.dart';

/// Settings: milestone target, evening evaluation, notifications, backups.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const ExportService _export = ExportService();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: const AdatanAppBar(section: 'Settings'),
      body: SafeArea(
        bottom: false,
        child: SettingsBody(
          onEditMilestone: () => _editMilestone(context, ref),
          onToggleMilestoneVisibility: () => ref
              .read(settingsProvider.notifier)
              .setShowMilestone(!ref.read(settingsProvider).showMilestone),
          onManageHabits: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ManageHabitsScreen(),
            ),
          ),
          onToggleRecovery: () {
            final view = ref.read(dayViewProvider);
            ref
                .read(habitActionsProvider)
                .setRecovery(view.day, !view.recoveryActive);
          },
          onPickEveningTime: () => _pickEveningTime(context, ref),
          onSendTestNotification: () => _sendTestNotification(context, ref),
          onExportPlainJson: () => _exportPlainJson(context, ref),
          onExportEncrypted: () => _exportEncrypted(context, ref),
          onImportBackup: () => _importBackup(context, ref),
          onReset: () => _confirmReset(context, ref),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- handlers
  Future<void> _editMilestone(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final draft = await showMilestoneEditSheet(
      context,
      title: settings.milestoneTitle,
      date: settings.milestoneDate,
      show: settings.showMilestone,
    );
    if (draft == null || !context.mounted) return;
    final notifier = ref.read(settingsProvider.notifier);
    notifier.setMilestoneTitle(draft.title);
    notifier.setMilestoneDate(draft.date);
    notifier.setShowMilestone(draft.show);
    _say(context, 'Target utama diperbarui.');
  }

  Future<void> _pickEveningTime(BuildContext context, WidgetRef ref) async {
    final current = ref.read(settingsProvider).eveningReminderMinute;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: 'Jam Evaluasi Malam',
      cancelText: 'Batal',
      confirmText: 'Simpan',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    ref
        .read(settingsProvider.notifier)
        .setEveningReminderTime(picked.hour, picked.minute);
  }

  Future<void> _sendTestNotification(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final service = ref.read(notificationServiceProvider);
    // Re-ask first: the permission can have been revoked since startup, and a
    // silent no-op would look like a broken test.
    final status = await service.initialize();
    final sent = await service.sendTestNotification();
    if (!context.mounted) return;
    if (!sent) {
      _say(
        context,
        'Tidak ada yang dikirim. Cek izin notifikasi di pengaturan sistem.',
      );
      return;
    }
    final mode = status.remindersExact
        ? NotificationCopy.scheduleModeExact
        : NotificationCopy.scheduleModeInexact;
    _say(
      context,
      status.allGranted
          ? 'Dikirim: 1 instan + 1 dalam 3 detik ($mode). '
                'Cek notifikasi sekarang.'
          : 'Dikirim, tapi izin belum lengkap '
                '(notifikasi: ${status.notificationsGranted ? 'ok' : 'diblokir'}, '
                'alarm tepat: ${status.exactAlarmsGranted ? 'ok' : 'ditolak'}, '
                'pengingat: $mode).',
    );
  }

  Future<void> _exportPlainJson(BuildContext context, WidgetRef ref) async {
    final json = ref.read(settingsProvider.notifier).exportPlainJson();
    final result = await _export.shareJson(
      content: json,
      fileStem: adatanFileStem(DateTime.now()),
    );
    if (!context.mounted) return;
    _say(
      context,
      result.ok
          ? 'Backup JSON disiapkan: ${result.path}'
          : 'Export gagal: ${result.error}',
    );
  }

  Future<void> _exportEncrypted(BuildContext context, WidgetRef ref) async {
    final passphrase = await showBackupPassphraseSheet(context);
    if (passphrase == null || !context.mounted) return;
    final String envelope;
    try {
      envelope = ref
          .read(settingsProvider.notifier)
          .exportEncrypted(passphrase);
    } on FormatException catch (error) {
      _say(context, error.message);
      return;
    }
    final result = await _export.shareEncrypted(
      content: envelope,
      fileStem: adatanFileStem(DateTime.now()),
    );
    if (!context.mounted) return;
    _say(
      context,
      result.ok
          ? 'Backup terenkripsi (AES-256) disiapkan: ${result.path}'
          : 'Export gagal: ${result.error}',
    );
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final request = await showBackupImportSheet(context);
    if (request == null || !context.mounted) return;
    final notifier = ref.read(settingsProvider.notifier);
    try {
      if (request.isEncrypted) {
        await notifier.importEncrypted(request.payload, request.passphrase);
      } else {
        await notifier.importPlainJson(request.payload);
      }
    } on FormatException catch (error) {
      if (context.mounted) _say(context, 'Import gagal: ${error.message}');
      return;
    } on Object catch (error) {
      if (context.mounted) _say(context, 'Import gagal: $error');
      return;
    }
    if (!context.mounted) return;
    _say(context, 'Backup dipulihkan. Seluruh data lokal sudah digantikan.');
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerLowest,
        shape: const RoundedRectangleBorder(
          borderRadius: AppTheme.cardBorderRadius,
        ),
        title: const Text('Reset semua data?'),
        content: const Text(
          'Seluruh habit, riwayat, catatan, dan setelan target akan dihapus. '
          'Aplikasi kembali ke kondisi kosong seperti baru dipasang. Tindakan '
          'ini tidak dapat dibatalkan.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.error,
              minimumSize: const Size(0, AppTheme.touchTarget),
            ),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    ref.read(habitActionsProvider).resetAll();
    if (!context.mounted) return;
    _say(context, 'Semua data telah direset.');
  }

  void _say(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
