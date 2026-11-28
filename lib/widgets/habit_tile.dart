import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/daily_habit_item.dart';
import 'habit_checkbox.dart';

/// One ledger row — the PRD's habit card.
///
/// * left: `26x26px` rounded checkbox in a `48px` target, light haptic on tick;
/// * centre: habit title + italic note preview;
/// * recovery styling: `1px` `#D97706` border and `#FFFBEB` tint, stating
///   `Mode Pemulihan: …` for a high-effort habit on a recovery day;
/// * right: `HH:mm` badge + note affordance.
class HabitTile extends StatelessWidget {
  const HabitTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onEditNote,
    this.onLongPress,
    this.locked = false,
  });

  final DailyHabitItem item;
  final VoidCallback onToggle;
  final VoidCallback onEditNote;
  final VoidCallback? onLongPress;

  /// Locks the row for future days, which the date navigator cannot reach.
  final bool locked;

  /// The alternative to name in the recovery banner, or null when none applies.
  String? get _recoveryLabel => item.recoveryLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final habit = item.habit;
    final adapted = _recoveryLabel != null;

    return Semantics(
      button: true,
      label:
          '${habit.title}, ${habit.timeLabel}, '
          '${item.done ? 'selesai' : 'belum selesai'}',
      child: Material(
        color: adapted
            ? AppTheme.tertiaryFixed
            : AppTheme.surfaceContainerLowest,
        borderRadius: AppTheme.cardBorderRadius,
        child: InkWell(
          onLongPress: onLongPress,
          borderRadius: AppTheme.cardBorderRadius,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: AppTheme.cardBorderRadius,
              border: Border.all(
                color: adapted
                    ? AppTheme.tertiary
                    : AppTheme.surfaceContainerHigh,
                width: AppTheme.cardBorderWidth,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(left: 4, right: 2),
                    child: HapticHabitCheckbox(
                      checked: item.done,
                      recovery: adapted,
                      enabled: !locked,
                      onTap: onToggle,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (adapted)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.healing,
                                    size: 13,
                                    color: AppTheme.tertiary,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Mode Pemulihan: $_recoveryLabel',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall!.copyWith(
                                        color: AppTheme.onTertiaryFixed,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            habit.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyLarge!.copyWith(
                              color: item.done
                                  ? AppTheme.secondary
                                  : AppTheme.onSurface,
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              decoration: item.done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            item.hasNote
                                ? item.notePreview
                                : 'Belum ada catatan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall!.copyWith(
                              color: AppTheme.secondary.withValues(
                                alpha: item.hasNote ? 0.9 : 0.6,
                              ),
                              fontStyle: item.hasNote
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: item.done
                                ? AppTheme.secondaryContainer
                                : AppTheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            habit.timeLabel,
                            style: AppTheme.tabular(
                              textTheme.labelSmall!.copyWith(
                                color: item.done
                                    ? AppTheme.onSecondaryContainer
                                    : AppTheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: AppTheme.touchTarget,
                          height: 38,
                          child: IconButton(
                            onPressed: locked ? null : onEditNote,
                            tooltip: item.hasNote
                                ? 'Sunting catatan'
                                : 'Tambah catatan',
                            icon: Icon(
                              Icons.edit_note,
                              size: 19,
                              color: locked
                                  ? AppTheme.outlineVariant
                                  : AppTheme.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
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
