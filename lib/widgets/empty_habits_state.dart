import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'adatan_card.dart';

/// Tactical empty state for a database with zero habits.
///
/// `PRD.md` §3 Screen 1 item 4: a bordered card that explains the offline-first
/// workflow, with the primary path (create the first habit) and the opt-in
/// starter packs.
class EmptyHabitsState extends StatelessWidget {
  const EmptyHabitsState({
    super.key,
    required this.onCreateFirstHabit,
    required this.onLoadTemplate,
  });

  /// Primary CTA — opens the add-habit sheet.
  final VoidCallback onCreateFirstHabit;

  /// Secondary CTA — opens the template picker sheet.
  final VoidCallback onLoadTemplate;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return AdatanCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.primaryFixed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.playlist_add_check,
                  size: 19,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mulai dari nol',
                  style: textTheme.headlineSmall!.copyWith(
                    color: AppTheme.onSurface,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Tidak ada satu pun habit di perangkat ini. Semua jadwal, catatan, '
            'dan riwayat tersimpan lokal di SQLite, tanpa akun, tanpa server, '
            'tanpa telemetri. Buat habitmu sendiri, atau muat paket template '
            'netral untuk mencoba lebih dulu.',
            style: textTheme.bodySmall!.copyWith(
              color: AppTheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppTheme.spaceLg),
          FilledButton.icon(
            onPressed: onCreateFirstHabit,
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Buat Habit Pertama'),
          ),
          const SizedBox(height: AppTheme.spaceSm),
          OutlinedButton.icon(
            onPressed: onLoadTemplate,
            icon: const Icon(Icons.auto_awesome_motion, size: 18),
            label: const Text('Muat Template Cepat'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: AppTheme.onSurface,
              side: const BorderSide(color: AppTheme.onSurface),
              textStyle: textTheme.titleSmall,
              shape: const RoundedRectangleBorder(
                borderRadius: AppTheme.cardBorderRadius,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
