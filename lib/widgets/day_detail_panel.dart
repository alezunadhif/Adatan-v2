import 'package:material_ui/material_ui.dart';

import '../core/formatting.dart';
import '../core/theme/app_theme.dart';
import '../models/daily_habit_item.dart';
import '../models/habit_model.dart';
import '../providers/history_provider.dart';
import 'adatan_card.dart';

/// Read-only breakdown of the tapped day: scheduled habits, Recovery Mode
/// status and the notes logged that day.
class DayDetailPanel extends StatelessWidget {
  const DayDetailPanel({super.key, required this.detail});

  final DayDetail detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final snapshot = detail.snapshot;
    final complete = snapshot.isComplete && snapshot.hasData;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(
              Icons.calendar_today,
              size: 16,
              color: AppTheme.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                Fmt.dayMonthYear(snapshot.date),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium!.copyWith(
                  color: AppTheme.onSurface,
                  fontSize: 15,
                ),
              ),
            ),
            StatusChip(
              label: complete
                  ? '100% Tuntas'
                  : snapshot.hasData
                  ? '${Fmt.percent(snapshot.readiness)} Terpenuhi'
                  : 'Tanpa data',
              foreground: complete
                  ? AppTheme.onPrimaryFixed
                  : AppTheme.onSurfaceVariant,
              background: complete
                  ? AppTheme.primaryFixed
                  : AppTheme.surfaceContainerLow,
              icon: complete ? Icons.check_circle : null,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceSm),
        if (snapshot.recoveryActive)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spaceSm),
            child: StatusChip(
              label: 'Recovery Mode aktif hari ini',
              foreground: AppTheme.onTertiaryFixed,
              background: AppTheme.tertiaryFixed,
              borderColor: AppTheme.tertiary,
              icon: Icons.healing,
            ),
          ),
        if (detail.rows.isEmpty)
          AdatanCard(
            padding: const EdgeInsets.all(AppTheme.spaceMd),
            child: Text(
              'Tidak ada habit terjadwal pada hari ini.',
              style: textTheme.bodySmall!.copyWith(
                color: AppTheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final row in detail.rows)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spaceSm),
              child: _LogCard(row: row),
            ),
      ],
    );
  }
}

class _LogCard extends StatelessWidget {
  const _LogCard({required this.row});

  final DailyHabitItem row;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final habit = row.habit;
    final label = habit.unitLabel ?? (row.done ? 'Tuntas' : 'Belum');

    return AdatanCard(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _iconFor(habit.block),
                  size: 17,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      habit.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall!.copyWith(
                        color: AppTheme.onSurface,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${habit.block.pillLabel} • ${Fmt.hhmm(habit.hour, habit.minute)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall!.copyWith(
                        color: AppTheme.secondary,
                        fontWeight: FontWeight.w400,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer.withValues(alpha: 0.1),
                  borderRadius: AppTheme.pillBorderRadius,
                ),
                child: Text(
                  label,
                  style: textTheme.labelSmall!.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          if (row.hasNote) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        row.done ? Icons.done_all : Icons.analytics,
                        size: 13,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        row.done ? 'Catatan Performa' : 'Catatan Rencana',
                        style: textTheme.labelSmall!.copyWith(
                          color: AppTheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    row.notePreview,
                    style: textTheme.bodySmall!.copyWith(
                      color: AppTheme.onSurface,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static IconData _iconFor(TimeBlock block) => switch (block) {
    TimeBlock.pagi => Icons.wb_twilight,
    TimeBlock.siangSore => Icons.wb_sunny,
    TimeBlock.malam => Icons.bedtime,
  };
}
