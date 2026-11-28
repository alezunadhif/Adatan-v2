import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../providers/history_provider.dart';
import 'adatan_card.dart';

/// The three monthly metric tiles: Current Streak, Konsistensi, Hari Aktif.
class HistorySummaryRow extends StatelessWidget {
  const HistorySummaryRow({super.key, required this.tiles});

  final List<MetricTileData> tiles;

  static const List<IconData> _icons = <IconData>[
    Icons.local_fire_department,
    Icons.query_stats,
    Icons.task_alt,
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (var i = 0; i < tiles.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: MetricTile(
              label: tiles[i].label,
              value: tiles[i].value,
              unit: tiles[i].unit,
              caption: tiles[i].caption,
              icon: _icons[i % _icons.length],
              iconColor: tiles[i].captionAccent == TileAccent.primary
                  ? AppTheme.primary
                  : AppTheme.secondary,
              captionColor: tiles[i].captionAccent == TileAccent.primary
                  ? AppTheme.primary
                  : AppTheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
