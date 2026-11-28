import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/habit_model.dart';
import 'adatan_card.dart';

/// One row of `ManageHabitsScreen`: definition summary, pause switch, edit and
/// delete affordances.
class HabitManageTile extends StatelessWidget {
  const HabitManageTile({
    super.key,
    required this.habit,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  final HabitModel habit;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static const List<String> _dayLabels = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  String get _daysLabel {
    final days = habit.days.toList()..sort();
    if (days.length == 7) return 'Setiap hari';
    return days.map((day) => _dayLabels[day - 1]).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final paused = !habit.isActive;

    return Opacity(
      opacity: paused ? 0.6 : 1,
      child: AdatanCard(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.spaceMd,
          AppTheme.spaceSm,
          AppTheme.spaceSm,
          AppTheme.spaceSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        habit.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall!.copyWith(
                          color: AppTheme.onSurface,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${habit.block.pillLabel} • ${habit.timeLabel} • '
                        '$_daysLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall!.copyWith(
                          color: AppTheme.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(value: habit.isActive, onChanged: onToggleActive),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: <Widget>[
                if (habit.isHighEffort) ...<Widget>[
                  StatusChip(
                    label: 'Intensitas Tinggi',
                    foreground: AppTheme.onTertiaryFixed,
                    background: AppTheme.tertiaryFixed,
                    borderColor: AppTheme.tertiary,
                    icon: Icons.bolt,
                    compact: true,
                  ),
                  const SizedBox(width: 6),
                ],
                if (habit.reminderMinute != null)
                  StatusChip(
                    label: 'Pengingat ${habit.reminderLabel}',
                    foreground: AppTheme.primary,
                    background: AppTheme.primaryFixed,
                    borderColor: AppTheme.primaryFixedDim,
                    icon: Icons.alarm,
                    compact: true,
                  ),
                const Spacer(),
                if (paused)
                  Text(
                    'Dijeda',
                    style: textTheme.labelSmall!.copyWith(
                      color: AppTheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                IconButton(
                  onPressed: onEdit,
                  tooltip: 'Sunting habit',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  color: AppTheme.onSurfaceVariant,
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Hapus habit',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  color: AppTheme.error,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
