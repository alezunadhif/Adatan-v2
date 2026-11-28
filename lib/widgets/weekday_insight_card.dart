import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../providers/history_provider.dart';
import 'adatan_card.dart';

/// Weekday weak-spot insight: one analytical sentence plus the per-weekday
/// completion rate behind it.
///
/// The rate's denominator is the number of habit slots scheduled on that
/// weekday, so a barely-used weekday is not flattered by one perfect day.
class WeekdayInsightCard extends StatelessWidget {
  const WeekdayInsightCard({super.key, required this.insight});

  final WeekdayInsight insight;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final weakest = insight.weakest;

    return AdatanCard(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.insights,
                size: 16,
                color: AppTheme.secondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: MicroLabel('Titik Rawan Mingguan', letterSpacing: 0.9),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            insight.message,
            style: textTheme.bodySmall!.copyWith(
              color: AppTheme.onSurface,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Row(
            children: <Widget>[
              for (final stat in insight.stats)
                Expanded(
                  child: _WeekdayBar(
                    label: stat.shortLabel,
                    percent: stat.hasData ? stat.percent : null,
                    rate: stat.rate,
                    weakest: weakest != null && stat.weekday == weakest.weekday,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekdayBar extends StatelessWidget {
  const _WeekdayBar({
    required this.label,
    required this.percent,
    required this.rate,
    required this.weakest,
  });

  final String label;

  /// Null when no habit was scheduled on this weekday inside the window.
  final int? percent;

  final double rate;
  final bool weakest;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final value = percent;
    final accent = weakest ? AppTheme.tertiary : AppTheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1.5),
      child: Column(
        children: <Widget>[
          Text(
            '${value ?? '—'}',
            style: AppTheme.tabular(
              textTheme.labelSmall!.copyWith(
                color: value == null
                    ? AppTheme.onSurfaceVariant
                    : (weakest ? AppTheme.tertiary : AppTheme.onSurface),
                fontWeight: weakest ? FontWeight.w800 : FontWeight.w600,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(height: 3),
          ProgressTrack(
            value: rate,
            height: 28,
            color: accent,
            trackColor: AppTheme.surfaceContainerLow,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: textTheme.labelSmall!.copyWith(
              color: weakest ? AppTheme.tertiary : AppTheme.onSurfaceVariant,
              fontWeight: weakest ? FontWeight.w700 : FontWeight.w500,
              fontSize: 9.5,
            ),
          ),
        ],
      ),
    );
  }
}
