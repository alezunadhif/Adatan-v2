import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/readiness.dart';

/// One cell of the consistency heatmap: day number + status dot.
class HeatmapCell extends StatelessWidget {
  const HeatmapCell({
    super.key,
    required this.date,
    required this.band,
    required this.isToday,
    required this.isFuture,
    required this.selected,
    required this.onTap,
    required this.semanticsLabel,
  });

  final DateTime date;
  final ReadinessBand band;
  final bool isToday;
  final bool isFuture;
  final bool selected;
  final VoidCallback onTap;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    // The reference shows the selected day as a solid dark rounded tile.
    final fg = selected
        ? AppTheme.surfaceContainerLowest
        : AppTheme.onSurface;
    final showDot = !isFuture && band != ReadinessBand.noData;

    return Semantics(
      button: !isFuture,
      container: true,
      selected: selected,
      label: semanticsLabel,
      child: Opacity(
        opacity: isFuture ? 0.3 : 1,
        child: Material(
          color: selected ? AppTheme.onSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.spaceSm),
          child: InkWell(
            // A future day is not selectable; only elapsed days open.
            onTap: isFuture ? null : onTap,
            borderRadius: BorderRadius.circular(AppTheme.spaceSm),
            child: SizedBox(
              height: 40,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    '${date.day}',
                    style: AppTheme.tabular(
                      textTheme.labelSmall!.copyWith(
                        color: fg,
                        fontWeight: isToday || selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  // A future day, or a day with nothing scheduled, shows no
                  // status dot: an empty day is not a failed day.
                  SizedBox(
                    width: 6,
                    height: 6,
                    child: showDot
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: band.dotColor,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Legend row for the heatmap status colours.
class HeatmapLegend extends StatelessWidget {
  const HeatmapLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceSm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          _entry(ReadinessBand.optimal.dotColor, '80–100% Hijau'),
          _entry(ReadinessBand.recovery.dotColor, '40–79% Kuning'),
          _entry(ReadinessBand.rest.dotColor, '<40% Abu'),
        ],
      ),
    );
  }

  Widget _entry(Color color, String label) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.textTheme.labelSmall!.copyWith(
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
                fontSize: 9.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Monday-first weekday header for the heatmap grid.
class HeatmapWeekdayHeader extends StatelessWidget {
  const HeatmapWeekdayHeader({super.key});

  static const List<String> _labels = <String>[
    'SEN',
    'SEL',
    'RAB',
    'KAM',
    'JUM',
    'SAB',
    'MIN',
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final label in _labels)
          Expanded(
            child: Center(
              child: Text(
                label,
                style: AppTheme.textTheme.labelSmall!.copyWith(
                  color: AppTheme.secondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
