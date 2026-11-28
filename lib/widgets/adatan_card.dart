import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Standard card: white surface, hairline border, 12px radius, no shadow.
class AdatanCard extends StatelessWidget {
  const AdatanCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.spaceLg),
    this.background,
    this.borderColor,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? background;
  final Color? borderColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        color: background ?? AppTheme.surfaceContainerLowest,
        borderRadius: AppTheme.cardBorderRadius,
        border: Border.all(
          color: borderColor ?? AppTheme.surfaceContainerHigh,
          width: AppTheme.cardBorderWidth,
        ),
      ),
      child: content,
    );
    if (onTap == null && onLongPress == null) return decorated;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: background ?? AppTheme.surfaceContainerLowest,
          borderRadius: AppTheme.cardBorderRadius,
          border: Border.all(
            color: borderColor ?? AppTheme.surfaceContainerHigh,
            width: AppTheme.cardBorderWidth,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: AppTheme.cardBorderRadius,
          child: content,
        ),
      ),
    );
  }
}

/// Uppercase micro-label (`TARGET UTAMA`, `PAGI`).
class MicroLabel extends StatelessWidget {
  const MicroLabel(
    this.text, {
    super.key,
    this.color,
    this.letterSpacing = 1.1,
    this.weight = FontWeight.w700,
  });

  final String text;
  final Color? color;
  final double letterSpacing;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTheme.textTheme.labelSmall!.copyWith(
        letterSpacing: letterSpacing,
        fontWeight: weight,
        color: color ?? AppTheme.secondary,
      ),
    );
  }
}

/// Rounded status pill (`OPTIMAL`, `Recovery Active`, `Tuntas`).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.borderColor,
    this.icon,
    this.compact = false,
  });

  final String label;
  final Color foreground;
  final Color background;
  final Color? borderColor;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 22),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppTheme.pillBorderRadius,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.textTheme.labelSmall!.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress track: `height` thumbless bar, rounded, per the design tokens.
class ProgressTrack extends StatelessWidget {
  const ProgressTrack({
    super.key,
    required this.value,
    this.height = 8,
    this.color = AppTheme.primary,
    this.trackColor = AppTheme.surfaceContainer,
  });

  final double value;
  final double height;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: <Widget>[
            ColoredBox(color: trackColor, child: const SizedBox.expand()),
            FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              child: ColoredBox(color: color, child: const SizedBox.expand()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section heading row: uppercase label on the left, counter on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.trailingColor,
  });

  final String title;
  final String? trailing;
  final Color? trailingColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: MicroLabel(title, letterSpacing: 1.0),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: AppTheme.tabular(
                AppTheme.textTheme.labelSmall!.copyWith(
                  color: trailingColor ?? AppTheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Metric tile used in the History header row.
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.caption,
    this.unit,
    this.iconColor,
    this.captionColor,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData icon;
  final String caption;
  final Color? iconColor;
  final Color? captionColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return AdatanCard(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall!.copyWith(
                    color: AppTheme.onSurfaceVariant,
                  ),
                ),
              ),
              Icon(icon, size: 17, color: iconColor ?? AppTheme.secondary),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppTheme.statCompact.copyWith(
                      color: AppTheme.onSurface,
                    ),
                  ),
                ),
              ),
              if (unit != null)
                Text(
                  unit!,
                  style: textTheme.labelSmall!.copyWith(
                    color: AppTheme.onSurfaceVariant,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall!.copyWith(
              color: captionColor ?? AppTheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
