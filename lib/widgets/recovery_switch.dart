import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Recovery Mode pill for the Today app bar: amber highlight when ON.
///
/// Per day, not global: switching it adapts only the currently selected day's
/// high-effort habits, and never clears a completion that is already logged.
class RecoverySwitch extends StatelessWidget {
  const RecoverySwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return Semantics(
      toggled: value,
      button: true,
      label: 'Recovery Mode',
      child: InkWell(
        borderRadius: AppTheme.pillBorderRadius,
        onTap: () => onChanged(!value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: value
                ? AppTheme.tertiaryFixed
                : AppTheme.surfaceContainerLowest,
            borderRadius: AppTheme.pillBorderRadius,
            border: Border.all(
              color: value
                  ? AppTheme.tertiary
                  : AppTheme.surfaceContainerHigh,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.healing,
                size: 14,
                color: value ? AppTheme.tertiary : AppTheme.secondary,
              ),
              const SizedBox(width: 5),
              Text(
                'Recovery',
                style: textTheme.labelSmall!.copyWith(
                  color: value
                      ? AppTheme.onTertiaryFixed
                      : AppTheme.secondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
              const SizedBox(width: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 28,
                height: 16,
                padding: const EdgeInsets.all(2),
                alignment: value
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: value
                      ? AppTheme.tertiaryContainer
                      : AppTheme.surfaceContainerHigh,
                  borderRadius: AppTheme.pillBorderRadius,
                ),
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: AppTheme.surfaceContainerLowest,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
