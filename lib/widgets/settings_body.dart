import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/accountability_quotes.dart';
import '../core/formatting.dart';
import '../core/theme/app_theme.dart';
import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import 'settings_tiles.dart';

/// The whole Settings list, kept out of the screen so the screen stays a thin
/// composition of Scaffold + body.
class SettingsBody extends ConsumerWidget {
  const SettingsBody({
    super.key,
    required this.onEditMilestone,
    required this.onPickEveningTime,
    required this.onSendTestNotification,
    required this.onExportPlainJson,
    required this.onExportEncrypted,
    required this.onImportBackup,
    required this.onManageHabits,
    required this.onReset,
    required this.onToggleMilestoneVisibility,
    required this.onToggleRecovery,
  });

  final VoidCallback onEditMilestone;
  final VoidCallback onPickEveningTime;
  final VoidCallback onSendTestNotification;
  final VoidCallback onExportPlainJson;
  final VoidCallback onExportEncrypted;
  final VoidCallback onImportBackup;
  final VoidCallback onManageHabits;
  final VoidCallback onReset;
  final VoidCallback onToggleMilestoneVisibility;
  final VoidCallback onToggleRecovery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(repositoryProvider);
    final view = ref.watch(dayViewProvider);
    final settings = ref.watch(settingsProvider);
    final permission = ref.watch(notificationStatusProvider);
    final textTheme = AppTheme.textTheme;

    final habits = repo.allHabits;
    final activeCount = habits.where((habit) => habit.isActive).length;
    final reminderCount = habits
        .where(
          (habit) =>
              habit.isActive &&
              habit.reminderMinute != null &&
              habit.days.isNotEmpty,
        )
        .length;
    final target = settings.milestoneDate;
    final days = target == null ? null : Fmt.daysUntil(view.today, target);
    final milestoneSet = settings.milestoneTitle != null && target != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.margin,
        AppTheme.spaceMd,
        AppTheme.margin,
        AppTheme.spaceXl * 3,
      ),
      children: <Widget>[
        Text(
          'Pengaturan',
          style: textTheme.headlineSmall!.copyWith(color: AppTheme.onSurface),
        ),
        const SizedBox(height: 1),
        Text(
          'Target, pengingat, dan data lokal',
          style: textTheme.labelSmall!.copyWith(
            color: AppTheme.onSurfaceVariant,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: AppTheme.spaceLg),
        SettingsSection(
          title: 'Target & Countdown Utama',
          children: <Widget>[
            SettingsRow(
              icon: Icons.flag_outlined,
              title: 'Target & Countdown Utama',
              subtitle: milestoneSet
                  ? '${settings.milestoneTitle} • ${Fmt.longDate(target)}'
                  : 'Belum diatur — tentukan nama target dan tanggalnya',
              trailing: SettingsValue(
                days == null ? 'Belum diatur' : '$days hari',
                accent: days == null
                    ? AppTheme.onSurfaceVariant
                    : AppTheme.primary,
              ),
              onTap: onEditMilestone,
            ),
            const Divider(height: 1),
            SettingsRow(
              icon: Icons.visibility_outlined,
              title: 'Kartu target di Home',
              subtitle: settings.showMilestone
                  ? 'Hitungan hari tampil di layar Today'
                  : 'Hitungan hari disembunyikan',
              trailing: SettingsValue(
                settings.showMilestone ? 'Tampil' : 'Disembunyikan',
                accent: settings.showMilestone
                    ? AppTheme.primary
                    : AppTheme.onSurfaceVariant,
                tabular: false,
              ),
              onTap: onToggleMilestoneVisibility,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceLg),
        SettingsSection(
          title: 'Habit',
          children: <Widget>[
            SettingsRow(
              icon: Icons.checklist_rtl,
              title: 'Kelola Daftar Habit',
              subtitle: habits.isEmpty
                  ? 'Belum ada habit terdaftar'
                  : '$activeCount aktif dari ${habits.length} habit',
              onTap: onManageHabits,
            ),
            const Divider(height: 1),
            SettingsRow(
              icon: Icons.healing,
              title: 'Mode recovery',
              subtitle: 'Penyesuaian habit intensitas tinggi hari ini',
              trailing: SettingsValue(
                view.recoveryActive ? 'Aktif' : 'Nonaktif',
                accent: view.recoveryActive
                    ? AppTheme.tertiary
                    : AppTheme.onSurfaceVariant,
                tabular: false,
              ),
              onTap: onToggleRecovery,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceLg),
        SettingsSection(
          title: 'Notifikasi',
          children: <Widget>[
            SettingsRow(
              icon: Icons.notifications_active_outlined,
              title: 'Pengingat habit',
              subtitle: 'Sesuai jam tiap habit, hanya pada hari yang dipilih',
              trailing: SettingsValue(
                '$reminderCount aktif',
                accent: reminderCount > 0
                    ? AppTheme.primary
                    : AppTheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 1),
            SettingsRow(
              icon: Icons.nightlight_outlined,
              title: 'Jam Evaluasi Malam',
              subtitle: NotificationCopy.evaluationTitle,
              trailing: SettingsValue(settings.eveningReminderLabel),
              onTap: onPickEveningTime,
            ),
            const Divider(height: 1),
            SettingsRow(
              icon: Icons.send_outlined,
              title: 'Tes Notifikasi Sekarang',
              subtitle:
                  'Kirim 1 notifikasi instan + 1 terjadwal (3 detik) untuk '
                  'memastikan popup, suara, dan getar jalan',
              onTap: onSendTestNotification,
            ),
            const Divider(height: 1),
            SettingsRow(
              icon: Icons.badge_outlined,
              title: 'Status izin notifikasi',
              subtitle: permission == null
                  ? 'Diperiksa saat aplikasi dibuka'
                  : 'Notifikasi: ${permission.notificationsGranted ? 'diizinkan' : 'diblokir'} '
                        '• Alarm tepat: ${permission.exactAlarmsGranted ? 'diizinkan' : 'ditolak'}\n'
                        'Pengingat jalan: ${permission.remindersExact ? NotificationCopy.scheduleModeExact : NotificationCopy.scheduleModeInexact}',
            ),
            const Divider(height: 1),
            const NotificationBatteryNote(),
          ],
        ),
        const SizedBox(height: AppTheme.spaceLg),
        SettingsSection(
          title: 'Backup & Restore',
          children: <Widget>[
            SettingsRow(
              icon: Icons.data_object,
              title: 'Export Plain JSON',
              subtitle: 'Seluruh habit, riwayat, dan setelan sebagai JSON',
              onTap: onExportPlainJson,
            ),
            const Divider(height: 1),
            SettingsRow(
              icon: Icons.lock_outline,
              title: 'Export Encrypted Backup (AES-256)',
              subtitle:
                  'Sandi pengguna, PBKDF2-HMAC-SHA256, berkas .adatan.enc',
              onTap: onExportEncrypted,
            ),
            const Divider(height: 1),
            SettingsRow(
              icon: Icons.restore,
              title: 'Import Backup',
              subtitle: 'Plain JSON atau .adatan.enc di dalam satu transaksi',
              onTap: onImportBackup,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceLg),
        SettingsSection(
          title: 'Data',
          children: <Widget>[
            SettingsRow(
              icon: Icons.storage,
              title: 'Database SQLite',
              subtitle: repo.databasePath ?? 'Basis data sementara (memori)',
            ),
            const Divider(height: 1),
            SettingsRow(
              icon: Icons.delete_outline,
              title: 'Reset semua data',
              subtitle: 'Hapus seluruh habit dan riwayat, kembali ke kosong',
              destructive: true,
              onTap: onReset,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceLg),
        Center(
          child: Text(
            "'Adatan v2 • Local-first habit engine\n"
            'Tanpa akun, tanpa telemetri, seluruh data di perangkat ini.',
            textAlign: TextAlign.center,
            style: textTheme.labelSmall!.copyWith(
              color: AppTheme.outline,
              fontWeight: FontWeight.w400,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
