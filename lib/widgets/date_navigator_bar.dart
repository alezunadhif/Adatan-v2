import 'package:material_ui/material_ui.dart';

import '../core/formatting.dart';
import '../core/theme/app_theme.dart';

/// Inline day navigator: `<  Selasa, 24 Nov  >` plus a `Hari Ini` pill.
///
/// `PRD.md` §3 Screen 1: unlimited past navigation, forward navigation disabled
/// while the selected day is today, and a one-tap way back whenever the
/// selection has moved into the past.
class DateNavigatorBar extends StatelessWidget implements PreferredSizeWidget {
  const DateNavigatorBar({
    super.key,
    required this.day,
    required this.today,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  static const double _height = 36;

  /// Currently selected day.
  final DateTime day;

  /// Today's local midnight.
  final DateTime today;

  final VoidCallback onPrevious;

  /// Null disables the control; today is the last reachable day.
  final VoidCallback? onNext;

  final VoidCallback onToday;

  bool get _isToday => day == today;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return SizedBox(
      height: _height,
      child: Row(
        children: <Widget>[
          _ChevronButton(
            icon: Icons.chevron_left,
            tooltip: 'Hari sebelumnya',
            onPressed: onPrevious,
          ),
          Flexible(
            child: Text(
              Fmt.weekdayDayMonth(day),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.tabular(
                textTheme.titleSmall!.copyWith(
                  color: AppTheme.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
          _ChevronButton(
            icon: Icons.chevron_right,
            tooltip: 'Hari berikutnya',
            onPressed: onNext,
          ),
          const Spacer(),
          if (!_isToday)
            TextButton(
              onPressed: onToday,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primary,
                textStyle: textTheme.labelSmall,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppTheme.pillBorderRadius,
                ),
              ),
              child: const Text('Hari Ini'),
            ),
        ],
      ),
    );
  }
}

class _ChevronButton extends StatelessWidget {
  const _ChevronButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 20),
        color: AppTheme.onSurfaceVariant,
        disabledColor: AppTheme.outlineVariant,
      ),
    );
  }
}
