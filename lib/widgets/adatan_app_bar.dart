import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Fixed top bar from the reference shell.
///
/// Deliberately minimal: brand mark, wordmark, an optional section crumb, an
/// optional right-hand control and an optional second row. There are no
/// notification or profile actions — the app is single-user, so those
/// affordances would be dead controls.
class AdatanAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdatanAppBar({
    super.key,
    required this.section,
    this.showBack = false,
    this.trailing,
    this.bottom,
  });

  /// `Today`, `History`, `Settings`, `Habits`.
  final String section;

  /// Renders a Material [BackButton] for pushed routes.
  final bool showBack;

  /// Right-hand control in the brand row (Today puts its Recovery switch here).
  final Widget? trailing;

  /// Second row under the brand row (Today puts its date navigator here).
  final PreferredSizeWidget? bottom;

  /// Height of the brand row.
  static const double _brandRowHeight = 56;

  @override
  Size get preferredSize => Size.fromHeight(
    _brandRowHeight +
        (bottom == null
            ? 0
            : bottom!.preferredSize.height + AppTheme.spaceSm),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          bottom: BorderSide(color: AppTheme.surfaceContainer, width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: _brandRowHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.margin,
                ),
                child: Row(
                  children: <Widget>[
                    if (showBack)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: BackButton(
                          color: AppTheme.onSurfaceVariant,
                        ),
                      ),
                    // Brand mark: the Adatan logo, not a generic icon.
                    // Decorative for assistive tech because the wordmark to its
                    // right already announces the app name.
                    SizedBox(
                      width: AppTheme.logoWidth,
                      height: AppTheme.logoHeight,
                      child: Image.asset(
                        AppTheme.logoAsset,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "'Adatan",
                      style: textTheme.titleMedium!.copyWith(
                        color: AppTheme.onSurface,
                        fontSize: 15,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '/',
                        style: textTheme.titleSmall!.copyWith(
                          color: AppTheme.onSurfaceVariant.withValues(
                            alpha: 0.4,
                          ),
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        section,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall!.copyWith(
                          color: AppTheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (trailing != null) ...<Widget>[
                      const Spacer(),
                      trailing!,
                    ],
                  ],
                ),
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsets.only(
                  left: AppTheme.spaceSm,
                  right: AppTheme.margin,
                  bottom: AppTheme.spaceSm,
                ),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}
