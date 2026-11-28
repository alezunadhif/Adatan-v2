import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Habit checkbox: a `26x26px` rounded box inside a `48px` touch target.
///
/// Ticking fires `HapticFeedback.lightImpact()` — the thumb confirms the tap
/// before the eyes do.
class HabitCheckbox extends StatelessWidget {
  const HabitCheckbox({
    super.key,
    required this.checked,
    required this.onTap,
    this.recovery = false,
    this.enabled = true,
  });

  final bool checked;

  /// Null disables the control (a future day, not yet reachable).
  final VoidCallback? onTap;

  final bool enabled;

  /// Recovery mode renders the check in the amber accent.
  final bool recovery;

  @override
  Widget build(BuildContext context) {
    final accent = recovery ? AppTheme.tertiary : AppTheme.primary;
    return Semantics(
      checked: checked,
      enabled: enabled,
      button: true,
      label: checked ? 'Tandai belum selesai' : 'Tandai selesai',
      child: SizedBox(
        width: AppTheme.touchTarget,
        height: AppTheme.touchTarget,
        child: InkResponse(
          onTap: enabled ? onTap : null,
          radius: 24,
          containedInkWell: true,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: checked ? accent : AppTheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm + 2),
                border: checked
                    ? null
                    : Border.all(color: AppTheme.outlineVariant, width: 1.5),
              ),
              child: checked
                  ? const Icon(
                      Icons.check,
                      size: 18,
                      color: AppTheme.onPrimary,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Ticks a habit through the haptic-confirming variant.
///
/// Kept next to the checkbox so every caller that wants the PRD's light-impact
/// feedback gets the same one.
class HapticHabitCheckbox extends StatelessWidget {
  const HapticHabitCheckbox({
    super.key,
    required this.checked,
    required this.onTap,
    this.recovery = false,
    this.enabled = true,
  });

  final bool checked;
  final VoidCallback onTap;
  final bool recovery;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return HabitCheckbox(
      checked: checked,
      recovery: recovery,
      enabled: enabled,
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
    );
  }
}
