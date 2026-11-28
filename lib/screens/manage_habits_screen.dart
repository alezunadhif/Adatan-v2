import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/habit_model.dart';
import '../providers/habit_provider.dart';
import '../widgets/adatan_app_bar.dart';
import '../widgets/adatan_card.dart';
import '../widgets/add_edit_habit_sheet.dart';
import '../widgets/habit_manage_tile.dart';
import '../widgets/template_picker_sheet.dart';

/// Manage every stored habit: edit, pause (keeps history) or delete.
class ManageHabitsScreen extends ConsumerWidget {
  const ManageHabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dataRevisionProvider);
    final habits = ref.watch(repositoryProvider).allHabits;
    final textTheme = AppTheme.textTheme;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: const AdatanAppBar(section: 'Habits', showBack: true),
      floatingActionButton: habits.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _add(context, ref),
              backgroundColor: AppTheme.inverseSurface,
              foregroundColor: AppTheme.surface,
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Habit'),
            ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.margin,
            AppTheme.spaceMd,
            AppTheme.margin,
            AppTheme.spaceXl * 3,
          ),
          children: <Widget>[
            Text(
              'Kelola Daftar Habit',
              style: textTheme.headlineSmall!.copyWith(
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              'Menyunting definisi berlaku untuk semua hari; riwayat yang sudah '
              'tercatat tidak ikut berubah.',
              style: textTheme.labelSmall!.copyWith(
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            if (habits.isEmpty)
              _EmptyManageCard(
                onCreate: () => _add(context, ref),
                onTemplate: () => _loadTemplate(context, ref),
              )
            else ...<Widget>[
              for (final habit in habits)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spaceSm),
                  child: HabitManageTile(
                    habit: habit,
                    onToggleActive: (value) => ref
                        .read(habitActionsProvider)
                        .setHabitActive(habit.id, value),
                    onEdit: () => _edit(context, ref, habit),
                    onDelete: () => _delete(context, ref, habit),
                  ),
                ),
              const SizedBox(height: AppTheme.spaceSm),
              TextButton.icon(
                onPressed: () => _loadTemplate(context, ref),
                icon: const Icon(Icons.auto_awesome_motion, size: 18),
                label: const Text('Muat Template Cepat'),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.primary,
                  textStyle: textTheme.titleSmall,
                  minimumSize: const Size(0, 40),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- handlers
  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final draft = await showAddEditHabitSheet(context);
    if (draft == null) return;
    ref.read(habitActionsProvider).addHabit(draft);
  }

  Future<void> _loadTemplate(BuildContext context, WidgetRef ref) async {
    final pack = await showTemplatePickerSheet(context);
    if (pack == null || !context.mounted) return;
    final inserted = ref
        .read(habitActionsProvider)
        .applyTemplatePack(pack.habits);
    if (!context.mounted) return;
    _say(context, '${inserted.length} habit dimuat.');
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    HabitModel habit,
  ) async {
    final draft = await showAddEditHabitSheet(context, habit: habit);
    if (draft == null) return;
    ref.read(habitActionsProvider).updateHabit(draft.applyTo(habit));
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    HabitModel habit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerLowest,
        shape: const RoundedRectangleBorder(
          borderRadius: AppTheme.cardBorderRadius,
        ),
        title: const Text('Hapus habit?'),
        content: Text(
          '"${habit.title}" beserta seluruh catatan riwayatnya akan dihapus. '
          'Untuk sekadar berhenti sementara, matikan sakelar aktif.',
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    ref.read(habitActionsProvider).deleteHabit(habit.id);
  }

  void _say(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _EmptyManageCard extends StatelessWidget {
  const _EmptyManageCard({required this.onCreate, required this.onTemplate});

  final VoidCallback onCreate;
  final VoidCallback onTemplate;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return AdatanCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Belum ada habit',
            style: textTheme.titleSmall!.copyWith(color: AppTheme.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            'Tambahkan habit pertama, atau muat satu paket template netral '
            'untuk mulai lebih cepat.',
            style: textTheme.bodySmall!.copyWith(
              color: AppTheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Buat Habit Pertama'),
          ),
          const SizedBox(height: AppTheme.spaceSm),
          OutlinedButton.icon(
            onPressed: onTemplate,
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
