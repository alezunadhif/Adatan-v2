import 'package:material_ui/material_ui.dart';

import '../core/formatting.dart';
import '../core/theme/app_theme.dart';

/// Month switcher pill: `< November 2026 >`.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.anchor,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime anchor;

  /// Null disables the chevron; the current month is the last reachable one.
  final VoidCallback? onNext;

  final VoidCallback onPrevious;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: AppTheme.pillBorderRadius,
        border: Border.all(color: AppTheme.surfaceContainerHigh),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _chevron(Icons.chevron_left, 'Bulan sebelumnya', onPrevious),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              Fmt.monthYear(anchor),
              style: AppTheme.tabular(
                AppTheme.textTheme.labelSmall!.copyWith(
                  color: AppTheme.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          _chevron(Icons.chevron_right, 'Bulan berikutnya', onNext),
        ],
      ),
    );
  }

  Widget _chevron(IconData icon, String tooltip, VoidCallback? onTap) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: onTap,
        tooltip: tooltip,
        icon: Icon(icon, size: 18),
        color: AppTheme.onSurfaceVariant,
        disabledColor: AppTheme.outlineVariant,
      ),
    );
  }
}
