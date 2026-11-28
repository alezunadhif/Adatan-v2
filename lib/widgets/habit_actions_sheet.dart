import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/habit_model.dart';

/// Long-press action for a ledger row.
enum HabitAction { edit, delete }

/// Action sheet offering edit/delete for [habit].
Future<HabitAction?> showHabitActionsSheet(
  BuildContext context, {
  required HabitModel habit,
  required bool locked,
}) {
  return showModalBottomSheet<HabitAction>(
    context: context,
    useSafeArea: true,
    builder: (sheetContext) {
      final textTheme = AppTheme.textTheme;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.margin,
            12,
            AppTheme.margin,
            AppTheme.spaceLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                  decoration: BoxDecoration(
                    color: AppTheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                habit.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium!.copyWith(
                  color: AppTheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${habit.block.sectionLabel} • ${habit.timeLabel}',
                style: textTheme.labelSmall!.copyWith(
                  color: AppTheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              _ActionTile(
                icon: Icons.edit_note,
                label: 'Sunting habit',
                subtitle: locked
                    ? 'Hari mendatang terkunci; hanya definisi habit yang berubah'
                    : 'Ubah nama, jadwal, atau alternatif recovery',
                onTap: () => Navigator.of(sheetContext).pop(HabitAction.edit),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              _ActionTile(
                icon: Icons.delete_outline,
                label: 'Hapus habit',
                subtitle: 'Hapus definisi dan seluruh catatan riwayatnya',
                destructive: true,
                onTap: () => Navigator.of(sheetContext).pop(HabitAction.delete),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final accent = destructive ? AppTheme.error : AppTheme.onSurface;
    return Material(
      color: AppTheme.surfaceContainerLow,
      borderRadius: AppTheme.cardBorderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppTheme.cardBorderRadius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceMd,
            vertical: 10,
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: accent),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      style: textTheme.titleSmall!.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      style: textTheme.labelSmall!.copyWith(
                        color: AppTheme.onSurfaceVariant,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
