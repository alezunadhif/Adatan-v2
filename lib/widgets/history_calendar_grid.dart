import 'package:material_ui/material_ui.dart';

import '../core/formatting.dart';
import '../core/theme/app_theme.dart';
import '../models/day_snapshot.dart';
import 'adatan_card.dart';
import 'heatmap.dart';

/// Month calendar grid, colour-coded by daily completion rate.
///
/// Emerald `>= 80%`, amber `40–79%`, muted red `< 40%` (see [HeatmapLegend]).
/// Future cells are inert: they cannot be selected.
class HistoryCalendarGrid extends StatelessWidget {
  const HistoryCalendarGrid({
    super.key,
    required this.days,
    required this.today,
    required this.selected,
    required this.onSelect,
  });

  final List<DaySnapshot> days;
  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final leadingBlanks = days.isEmpty ? 0 : days.first.date.weekday - 1;

    return AdatanCard(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      child: Column(
        children: <Widget>[
          const HeatmapWeekdayHeader(),
          const SizedBox(height: AppTheme.spaceSm),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 4,
            crossAxisSpacing: 2,
            childAspectRatio: 1.05,
            children: <Widget>[
              for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
              for (final snapshot in days)
                HeatmapCell(
                  key: ValueKey<String>('heat_${Fmt.isoDate(snapshot.date)}'),
                  date: snapshot.date,
                  band: snapshot.band,
                  isToday: snapshot.date == today,
                  isFuture: snapshot.date.isAfter(today),
                  selected: snapshot.date == selected,
                  semanticsLabel:
                      '${Fmt.longDate(snapshot.date)}: '
                      '${snapshot.hasData ? '${snapshot.done}/${snapshot.total} (${Fmt.percent(snapshot.readiness)})' : 'tanpa data'}',
                  onTap: () => onSelect(snapshot.date),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          const HeatmapLegend(),
        ],
      ),
    );
  }
}
