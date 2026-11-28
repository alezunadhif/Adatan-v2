import 'package:material_ui/material_ui.dart';

import '../core/formatting.dart';
import '../core/theme/app_theme.dart';
import '../models/day_snapshot.dart';
import '../models/readiness.dart';
import 'adatan_card.dart';

/// The Today hero: optional milestone countdown + daily completion bar.
///
/// `PRD.md` §3 Screen 1 item 3. Two shapes, nothing else:
/// * [showMilestone] `true` — user-defined target header with an inline edit
///   affordance, then the progress bar;
/// * [showMilestone] `false` — the countdown section is gone entirely and the
///   card is a clean daily progress card.
class HeroMilestoneCard extends StatelessWidget {
  const HeroMilestoneCard({
    super.key,
    required this.snapshot,
    required this.milestoneTitle,
    required this.milestoneDate,
    required this.showMilestone,
    required this.onEditMilestone,
  });

  final DaySnapshot snapshot;

  /// User-defined goal name; null when the user has not set one.
  final String? milestoneTitle;

  /// Target date; null when unconfigured.
  final DateTime? milestoneDate;

  /// Whether the countdown section renders at all.
  final bool showMilestone;

  /// Opens `MilestoneEditSheet` (or the Settings route to it).
  final VoidCallback onEditMilestone;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final recoveryActive = snapshot.recoveryActive;
    final band = snapshot.band;
    final accent = recoveryActive
        ? AppTheme.tertiary
        : (band == ReadinessBand.noData ? AppTheme.secondary : band.accentColor);
    final ratio = snapshot.hasData ? snapshot.readiness : 0.0;
    final target = milestoneDate;
    final title = milestoneTitle;

    return AdatanCard(
      borderColor: recoveryActive ? AppTheme.tertiary : null,
      background: recoveryActive ? AppTheme.tertiaryFixed : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (showMilestone) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      MicroLabel(
                        target == null ? 'Target Utama' : '${_daysLeft(target)} HARI MENUJU',
                        letterSpacing: 0.9,
                        color: recoveryActive
                            ? AppTheme.tertiary
                            : AppTheme.secondary,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title ?? 'Set Target Utama',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineSmall!.copyWith(
                          color: AppTheme.onSurface,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        target == null
                            ? 'Tentukan nama dan tanggal targetmu'
                            : Fmt.longDate(target),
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
                IconButton(
                  onPressed: onEditMilestone,
                  tooltip: 'Sunting target & countdown',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  color: AppTheme.onSurfaceVariant,
                ),
              ],
            ),
            const Divider(height: AppTheme.spaceLg),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    MicroLabel(
                      recoveryActive ? 'Progres Pemulihan' : 'Progres Harian',
                      letterSpacing: 0.9,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${snapshot.done} / ${snapshot.total} Selesai',
                      style: AppTheme.statCompact.copyWith(
                        color: AppTheme.onSurface,
                        fontSize: 26,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                snapshot.hasData ? '(${Fmt.percent(ratio)})' : '(tanpa habit)',
                style: AppTheme.tabular(
                  textTheme.titleSmall!.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ProgressTrack(value: ratio, color: accent, height: 8),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              StatusChip(
                label: recoveryActive ? 'RECOVERY MODE' : band.statusText,
                foreground: accent,
                background: recoveryActive
                    ? AppTheme.tertiaryFixed
                    : AppTheme.surfaceContainerLow,
                borderColor: recoveryActive
                    ? AppTheme.warning
                    : AppTheme.surfaceContainerHigh,
              ),
              const SizedBox(width: 6),
              if (snapshot.isComplete)
                StatusChip(
                  label: 'SEMUA SELESAI',
                  foreground: AppTheme.primary,
                  background: AppTheme.primaryFixed,
                  borderColor: AppTheme.primaryFixedDim,
                  icon: Icons.task_alt,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Whole days from the user's today to [target]; negative once it has passed.
  int _daysLeft(DateTime target) {
    final now = DateTime.now();
    return Fmt.daysUntil(now, target);
  }
}
