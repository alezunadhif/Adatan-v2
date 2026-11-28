import 'package:material_ui/material_ui.dart';

import '../core/formatting.dart';
import '../core/theme/app_theme.dart';
import '../models/daily_habit_item.dart';
import '../models/habit_model.dart';
import 'adatan_card.dart';
import 'habit_tile.dart';

/// One time block of the daily ledger: uppercase header, counter, habit cards.
class HabitBlockSection extends StatelessWidget {
  const HabitBlockSection({
    super.key,
    required this.block,
    required this.items,
    required this.onToggle,
    required this.onEditNote,
    required this.onLongPress,
    this.locked = false,
  });

  final TimeBlock block;
  final List<DailyHabitItem> items;
  final ValueChanged<DailyHabitItem> onToggle;
  final ValueChanged<DailyHabitItem> onEditNote;
  final ValueChanged<DailyHabitItem> onLongPress;

  /// True only for future days, which the date navigator cannot reach.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final done = items.where((item) => item.done).length;
    final allDone = done == items.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: block.sectionLabel,
          trailing: allDone
              ? '${Fmt.ratio(done, items.length)} Tuntas'
              : '${Fmt.ratio(done, items.length)} Selesai',
          trailingColor: allDone ? AppTheme.primary : AppTheme.secondary,
        ),
        const SizedBox(height: AppTheme.spaceSm),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spaceSm),
            child: HabitTile(
              item: item,
              locked: locked,
              onToggle: () => onToggle(item),
              onEditNote: () => onEditNote(item),
              onLongPress: () => onLongPress(item),
            ),
          ),
      ],
    );
  }
}

/// Past-day context banner: the ledger is being corrected, not today's plan.
class PastDayBanner extends StatelessWidget {
  const PastDayBanner({
    super.key,
    required this.day,
    required this.onBackToToday,
  });

  final DateTime day;
  final VoidCallback onBackToToday;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.tertiaryFixed,
        borderRadius: AppTheme.cardBorderRadius,
        border: Border.all(color: AppTheme.tertiaryFixedDim),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.edit_calendar,
            size: 17,
            color: AppTheme.tertiary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mengedit riwayat: ${Fmt.dayMonthYear(day)}',
              maxLines: 2,
              style: textTheme.labelMedium!.copyWith(
                color: AppTheme.onTertiaryFixed,
                fontSize: 11.5,
              ),
            ),
          ),
          TextButton(
            onPressed: onBackToToday,
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.tertiary,
              textStyle: textTheme.labelSmall,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Hari Ini'),
          ),
        ],
      ),
    );
  }
}

/// Habits exist, but none is scheduled on this weekday.
class NothingScheduled extends StatelessWidget {
  const NothingScheduled({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceXl),
      child: Column(
        children: <Widget>[
          const Icon(
            Icons.event_available,
            size: 30,
            color: AppTheme.outlineVariant,
          ),
          const SizedBox(height: AppTheme.spaceSm),
          Text(
            'Tidak ada habit terjadwal hari ini',
            textAlign: TextAlign.center,
            style: textTheme.titleSmall!.copyWith(
              color: AppTheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Ubah jadwal hari aktif sebuah habit, atau tambah habit baru '
            'lewat tombol + Habit.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall!.copyWith(
              color: AppTheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark slate pill FAB: `+ Habit`, bottom-right above the navigation bar.
class AddHabitFab extends StatelessWidget {
  const AddHabitFab({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.inverseSurface,
      borderRadius: AppTheme.pillBorderRadius,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppTheme.pillBorderRadius,
        child: Container(
          height: AppTheme.touchTarget,
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceLg),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.add, size: 20, color: AppTheme.surface),
              const SizedBox(width: 6),
              Text(
                'Habit',
                style: AppTheme.textTheme.titleSmall!.copyWith(
                  color: AppTheme.surface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
