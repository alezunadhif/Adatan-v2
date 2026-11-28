import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Design tokens for `'Adatan v2`.
///
/// The palette lives in [AppColors]; this class maps it onto the token names
/// every widget reads, plus the geometry, type scale and [ThemeData]. Token
/// names are the app-wide vocabulary — change a value here, never a call site.
abstract final class AppTheme {
  // ---------------------------------------------------------------- palette
  /// Screen background (`#F8FAFC`).
  static const Color surface = AppColors.background;

  /// Card surface (`#FFFFFF`).
  static const Color surfaceContainerLowest = AppColors.surface;

  /// Recessed fill (`#F1F5F9`).
  static const Color surfaceContainerLow = AppColors.surfaceMuted;

  /// Hairline border tone (`#E2E8F0`).
  static const Color surfaceContainer = AppColors.border;

  /// Border / selection tone (`#E2E8F0`).
  static const Color surfaceContainerHigh = AppColors.border;

  /// Strongest neutral tone (`#CBD5E1`).
  static const Color surfaceContainerHighest = AppColors.borderStrong;

  /// Primary text (`#0F172A`).
  static const Color onSurface = AppColors.textPrimary;

  /// Secondary text and notes (`#64748B`).
  static const Color onSurfaceVariant = AppColors.textSecondary;

  /// Muted / disabled text (`#94A3B8`).
  static const Color outline = AppColors.textMuted;

  /// Disabled outlines and dividers (`#E2E8F0`).
  static const Color outlineVariant = AppColors.border;

  /// Completed / success accent (`#059669`).
  static const Color primary = AppColors.success;
  static const Color primaryContainer = AppColors.successDark;
  static const Color onPrimary = AppColors.onAccent;
  static const Color primaryFixed = AppColors.successTint;
  static const Color primaryFixedDim = AppColors.successTintStrong;
  static const Color onPrimaryFixed = AppColors.onSuccessTint;

  /// Neutral accent for captions and inactive chrome (`#64748B`).
  static const Color secondary = AppColors.textSecondary;
  static const Color secondaryContainer = AppColors.surfaceMuted;
  static const Color onSecondaryContainer = AppColors.textPrimary;

  /// Recovery / warning accent (`#D97706`) and its `#FFFBEB` tint.
  static const Color tertiary = AppColors.warning;
  static const Color tertiaryContainer = AppColors.warningDark;
  static const Color tertiaryFixed = AppColors.warningTint;
  static const Color tertiaryFixedDim = AppColors.warningTintStrong;
  static const Color onTertiaryFixed = AppColors.onWarningTint;

  /// Dark inverse surface, used by the primary FAB and the segmented control.
  static const Color inverseSurface = AppColors.textPrimary;
  static const Color inverseOnSurface = AppColors.background;

  /// Alert / missed accent (`#DC2626`).
  static const Color error = AppColors.alert;
  static const Color onError = AppColors.onAccent;
  static const Color errorContainer = AppColors.alertTint;
  static const Color onErrorContainer = AppColors.onAlertTint;

  /// Completed-for-sure marker used by analytics cards.
  static const Color success = AppColors.success;
  static const Color warning = AppColors.warning;
  static const Color alert = AppColors.alert;

  // ------------------------------------------------------------------ brand
  /// In-app brand mark: the Adatan logo keyed to transparency and tightly
  /// cropped by `tool/prepare_branding_assets.py`.
  static const String logoAsset = 'assets/images/logo_appbar.png';

  /// Rendered height of the brand mark in the top bar.
  static const double logoHeight = 28;

  /// Width / height of [logoAsset]. Pinned so the box has a real size on the
  /// very first frame: an `Image` whose asset has not decoded yet reports an
  /// intrinsic width of 0, which would shift the wordmark beside it once the
  /// image landed.
  static const double logoAspectRatio = 427 / 286;

  /// Rendered width of the brand mark.
  static double get logoWidth => logoHeight * logoAspectRatio;

  // ------------------------------------------------------------- geometry
  static const double radiusSm = 6;
  static const double radius = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;

  static const double margin = 16;
  static const double gutter = 12;
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 24;

  /// Minimum touch target mandated by the design system.
  static const double touchTarget = 48;

  static const double hairline = 1;
  static const double cardBorderWidth = 1;

  static const Radius cardRadius = Radius.circular(radius);
  static const BorderRadius cardBorderRadius = BorderRadius.all(cardRadius);
  static const BorderRadius pillBorderRadius = BorderRadius.all(
    Radius.circular(9999),
  );

  // ------------------------------------------------------------- type scale
  static const String fontFamily = 'Plus Jakarta Sans';

  static TextStyle _tabular(TextStyle base) => base.copyWith(
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
  );

  static const TextStyle _headlineLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 38 / 32,
    letterSpacing: -0.8,
  );
  static const TextStyle _headlineLgMobile = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 32 / 26,
    letterSpacing: -0.52,
  );
  static const TextStyle _headlineMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 28 / 22,
    letterSpacing: -0.44,
  );
  static const TextStyle _headlineSm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 24 / 18,
    letterSpacing: -0.27,
  );
  static const TextStyle _titleMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 22 / 16,
    letterSpacing: -0.16,
  );
  static const TextStyle _titleSm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 20 / 14,
    letterSpacing: -0.07,
  );
  static const TextStyle _bodyLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 22 / 15,
  );
  static const TextStyle _bodyMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 18 / 13,
  );
  static const TextStyle _labelMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0.24,
  );
  static const TextStyle _labelSm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 14 / 11,
    letterSpacing: 0.44,
  );
  static const TextStyle _statDisplay = TextStyle(
    fontFamily: fontFamily,
    fontSize: 36,
    fontWeight: FontWeight.w800,
    height: 40 / 36,
    letterSpacing: -1.08,
  );
  static const TextStyle _statCompact = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 28 / 24,
    letterSpacing: -0.48,
  );

  /// Full type scale, colourless so callers can `.copyWith(color: …)`.
  static final TextTheme textTheme = TextTheme(
    displayLarge: _tabular(_statDisplay),
    displayMedium: _tabular(_statCompact),
    headlineLarge: _headlineLg,
    headlineMedium: _headlineMd,
    headlineSmall: _headlineSm,
    titleLarge: _headlineLgMobile,
    titleMedium: _titleMd,
    titleSmall: _titleSm,
    bodyLarge: _bodyLg,
    bodyMedium: _bodyMd,
    bodySmall: _labelMd,
    labelLarge: _labelMd,
    labelMedium: _labelMd,
    labelSmall: _labelSm,
  );

  /// Stat readouts (`142`, `86%`) — heavy and tabular, per the PRD rule that
  /// countdown numbers, dates and percentages use tabular figures.
  static TextStyle get statDisplay => _tabular(_statDisplay);
  static TextStyle get statCompact => _tabular(_statCompact);

  /// Uppercase micro-label used above every metric.
  static TextStyle get microLabel => _labelSm.copyWith(
    letterSpacing: 1.1,
    fontWeight: FontWeight.w700,
    color: secondary,
  );

  // ------------------------------------------------------------- helpers
  static TextStyle tabular(TextStyle style) => _tabular(style);

  static BoxDecoration get card => BoxDecoration(
    color: surfaceContainerLowest,
    borderRadius: cardBorderRadius,
    border: Border.all(color: surfaceContainerHigh.withValues(alpha: 0.6)),
  );

  static BoxDecoration get tintedCard => BoxDecoration(
    color: surfaceContainerLow,
    borderRadius: cardBorderRadius,
  );

  static ColorScheme get colorScheme => const ColorScheme(
    brightness: Brightness.light,
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: primaryContainer,
    onPrimaryContainer: Color(0xFFF0FDF4),
    primaryFixed: primaryFixed,
    primaryFixedDim: primaryFixedDim,
    onPrimaryFixed: onPrimaryFixed,
    onPrimaryFixedVariant: Color(0xFF065F46),
    secondary: secondary,
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: secondaryContainer,
    onSecondaryContainer: onSecondaryContainer,
    secondaryFixed: Color(0xFFF1F5F9),
    secondaryFixedDim: Color(0xFFCBD5E1),
    onSecondaryFixed: Color(0xFF0F172A),
    onSecondaryFixedVariant: Color(0xFF334155),
    tertiary: tertiary,
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: tertiaryContainer,
    onTertiaryContainer: Color(0xFFFFF7ED),
    tertiaryFixed: tertiaryFixed,
    tertiaryFixedDim: tertiaryFixedDim,
    onTertiaryFixed: onTertiaryFixed,
    onTertiaryFixedVariant: Color(0xFF78350F),
    error: error,
    onError: onError,
    errorContainer: errorContainer,
    onErrorContainer: onErrorContainer,
    surface: surface,
    onSurface: onSurface,
    surfaceDim: Color(0xFFE2E8F0),
    surfaceBright: surface,
    surfaceContainerLowest: surfaceContainerLowest,
    surfaceContainerLow: surfaceContainerLow,
    surfaceContainer: surfaceContainer,
    surfaceContainerHigh: surfaceContainerHigh,
    surfaceContainerHighest: surfaceContainerHighest,
    onSurfaceVariant: onSurfaceVariant,
    outline: outline,
    outlineVariant: outlineVariant,
    inverseSurface: inverseSurface,
    onInverseSurface: inverseOnSurface,
    inversePrimary: primaryFixedDim,
    surfaceTint: primary,
    scrim: Color(0xFF0F172A),
  );

  static ThemeData get themeData {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: surface,
      splashFactory: InkSparkle.splashFactory,
    );
    return base.copyWith(
      textTheme: base.textTheme.merge(textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: surfaceContainerHigh,
        thickness: hairline,
        space: hairline,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: primary,
          foregroundColor: onPrimary,
          textStyle: _titleSm,
          shape: const RoundedRectangleBorder(borderRadius: cardBorderRadius),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: onSurface,
        contentTextStyle: _titleSm.copyWith(color: surfaceContainerLowest),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: cardBorderRadius),
      ),
    );
  }
}
