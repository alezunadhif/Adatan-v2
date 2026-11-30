import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/formatting.dart';
import '../core/theme/app_theme.dart';

/// Readiness classification used by the Today hero and the History heatmap.
///
/// `>= 80%` optimal, `40–79%` recovery, `< 40%` rest. A day with nothing
/// scheduled has no data and is treated as [noData].
enum ReadinessBand {
  optimal('Optimal', 'Aktif Prima'),
  recovery('Recovery', 'Adaptif'),
  rest('Rest', 'Istirahat'),
  noData('Belum ada data', 'Kosong');

  const ReadinessBand(this.label, this.shortLabel);

  final String label;
  final String shortLabel;

  static ReadinessBand of(double readiness, {required bool hasData}) {
    if (!hasData) return ReadinessBand.noData;
    if (readiness >= 0.8) return ReadinessBand.optimal;
    if (readiness >= 0.4) return ReadinessBand.recovery;
    return ReadinessBand.rest;
  }

  /// Uppercase status text on the Today progress card.
  String get statusText => this == noData
      ? 'BELUM ADA HABIT'
      : '${label.toUpperCase()} READINESS';

  /// Dot colour on the history heatmap: emerald, amber, neutral slate.
  ///
  /// A day below 40% is *rest*, not failure, so it reads as a neutral slate
  /// rather than a red alarm. [noData] never renders a dot at all.
  Color get dotColor => switch (this) {
    optimal => AppColors.success,
    recovery => AppColors.warning,
    rest => AppColors.textMuted,
    noData => Colors.transparent,
  };

  /// Text colour for chips carrying this band.
  Color get accentColor => switch (this) {
    optimal => AppTheme.primary,
    recovery => AppTheme.tertiary,
    rest => AppTheme.alert,
    noData => AppTheme.secondary,
  };
}

/// Convenience for the hero percentage readout.
String readinessPercent(double readiness, {required bool hasData}) =>
    hasData ? Fmt.percent(readiness) : '0%';
