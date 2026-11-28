import 'package:material_ui/material_ui.dart';

import '../core/constants/accountability_quotes.dart';
import '../core/formatting.dart';
import '../core/theme/app_theme.dart';

/// A section of settings rows: uppercase micro-label above a bordered card.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppTheme.spaceSm),
          child: Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.textTheme.labelSmall!.copyWith(
              letterSpacing: 1.0,
              fontWeight: FontWeight.w700,
              color: AppTheme.secondary,
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerLowest,
            borderRadius: AppTheme.cardBorderRadius,
            border: Border.all(color: AppTheme.surfaceContainerHigh),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

/// One tappable settings row: icon tile, title, subtitle and trailing value.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceMd,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 18,
              color: destructive ? AppTheme.error : AppTheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: textTheme.titleSmall!.copyWith(
                    color: destructive ? AppTheme.error : AppTheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 2,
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
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 6),
            trailing!,
          ] else if (onTap != null) ...<Widget>[
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppTheme.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: AppTheme.cardBorderRadius,
      child: content,
    );
  }
}

/// Trailing readout used by several rows (`21:00`, `12 hari`, `3 aktif`).
class SettingsValue extends StatelessWidget {
  const SettingsValue(
    this.text, {
    super.key,
    this.accent = AppTheme.primary,
    this.tabular = true,
  });

  final String text;
  final Color accent;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final style = AppTheme.textTheme.labelSmall!.copyWith(
      color: accent,
      fontWeight: FontWeight.w700,
    );
    return Text(text, style: tabular ? AppTheme.tabular(style) : style);
  }
}

/// Informational note under the Notifikasi section.
///
/// One UI suspends alarms for battery-optimised apps ("Sleeping apps"), which
/// makes a correctly scheduled reminder look broken. No plugin can request the
/// exemption itself, so the user is pointed at the exact setting instead.
class NotificationBatteryNote extends StatelessWidget {
  const NotificationBatteryNote({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.battery_alert,
            size: 16,
            color: AppTheme.tertiary,
          ),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  NotificationCopy.oneUiBatteryTitle,
                  style: textTheme.titleSmall!.copyWith(
                    color: AppTheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  NotificationCopy.oneUiBatteryBody,
                  style: textTheme.labelSmall!.copyWith(
                    color: AppTheme.onSurfaceVariant,
                    fontWeight: FontWeight.w400,
                    fontSize: 10.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `2026-11` — the file stem for backups and exports.
String adatanFileStem(DateTime day) =>
    'adatan-${Fmt.isoDate(day).substring(0, 7)}';
