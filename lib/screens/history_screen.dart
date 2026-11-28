import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../providers/habit_provider.dart';
import '../providers/history_provider.dart';
import '../widgets/adatan_app_bar.dart';
import '../widgets/day_detail_panel.dart';
import '../widgets/history_calendar_grid.dart';
import '../widgets/history_month_switcher.dart';
import '../widgets/history_summary_row.dart';
import '../widgets/month_export_row.dart';
import '../widgets/weekday_insight_card.dart';

/// History & consistency: month summary, weak-spot insight, calendar grid and
/// the read-only detail of the tapped day.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key, this.onOpenDay});

  /// Called after a calendar cell selects a day, so the shell can show it.
  final ValueChanged<DateTime>? onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(monthSummaryProvider);
    final insight = ref.watch(weekdayInsightProvider);
    final day = ref.watch(selectedDayProvider);
    final today = ref.watch(todayProvider);
    final detail = ref.watch(dayDetailProvider(day));
    final textTheme = AppTheme.textTheme;
    final anchorNotifier = ref.read(monthAnchorProvider.notifier);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: const AdatanAppBar(section: 'History'),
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Riwayat & Konsistensi',
                        style: textTheme.headlineSmall!.copyWith(
                          color: AppTheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Log konsistensi & disiplin harian',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall!.copyWith(
                          color: AppTheme.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                MonthSwitcher(
                  anchor: summary.anchor,
                  onPrevious: () => anchorNotifier.shift(-1),
                  onNext: summary.canGoForward
                      ? () => anchorNotifier.shift(1)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceLg),
            HistorySummaryRow(tiles: summary.tiles),
            const SizedBox(height: AppTheme.spaceLg),
            WeekdayInsightCard(insight: insight),
            const SizedBox(height: AppTheme.spaceLg),
            HistoryCalendarGrid(
              days: summary.days,
              today: today,
              selected: day,
              onSelect: (selected) {
                ref
                    .read(selectedDayProvider.notifier)
                    .select(selected);
                onOpenDay?.call(selected);
              },
            ),
            const SizedBox(height: AppTheme.spaceLg),
            DayDetailPanel(detail: detail),
            const SizedBox(height: AppTheme.spaceLg),
            MonthExportRow(anchor: summary.anchor),
          ],
        ),
      ),
    );
  }
}
