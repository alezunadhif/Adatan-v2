import 'package:material_ui/material_ui.dart';

/// `'Adatan v2` palette, transcribed from `PRD.md` §2.
///
/// Strict light mode only: one soft off-white canvas, pure-white cards with a
/// `1px` hairline border and `0` elevation. Every colour in the app resolves
/// here through [AppTheme], so a token change lands in one place and no widget
/// hardcodes a hex value.
abstract final class AppColors {
  // ------------------------------------------------------------ canvas
  /// Background primary — Slate 50.
  static const Color background = Color(0xFFF8FAFC);

  /// Card / surface — pure white.
  static const Color surface = Color(0xFFFFFFFF);

  /// Recessed fill for inputs, chips and hover states — Slate 100.
  static const Color surfaceMuted = Color(0xFFF1F5F9);

  /// Selected / emphasised fill — Slate 200.
  static const Color surfaceSelected = Color(0xFFE2E8F0);

  /// Hairline border — Slate 200.
  static const Color border = Color(0xFFE2E8F0);

  /// Stronger border — Slate 300.
  static const Color borderStrong = Color(0xFFCBD5E1);

  // -------------------------------------------------------------- text
  /// Text primary — Slate 900.
  static const Color textPrimary = Color(0xFF0F172A);

  /// Text secondary / notes — Slate 500.
  static const Color textSecondary = Color(0xFF64748B);

  /// Disabled and placeholder text — Slate 400.
  static const Color textMuted = Color(0xFF94A3B8);

  // ----------------------------------------------------------- accents
  /// Completed / success — Emerald 600.
  static const Color success = Color(0xFF059669);
  static const Color successDark = Color(0xFF047857);
  static const Color successTint = Color(0xFFD1FAE5);
  static const Color successTintStrong = Color(0xFF6EE7B7);
  static const Color onSuccessTint = Color(0xFF064E3B);

  /// Recovery / warning — Amber 600, with the `#FFFBEB` card tint.
  static const Color warning = Color(0xFFD97706);
  static const Color warningDark = Color(0xFFB45309);
  static const Color warningTint = Color(0xFFFFFBEB);
  static const Color warningTintStrong = Color(0xFFFDE68A);
  static const Color onWarningTint = Color(0xFF92400E);

  /// Alert / missed — Red 600.
  static const Color alert = Color(0xFFDC2626);
  static const Color alertTint = Color(0xFFFEE2E2);
  static const Color onAlertTint = Color(0xFF991B1B);

  /// Label colour on any accent fill.
  static const Color onAccent = Color(0xFFFFFFFF);
}
