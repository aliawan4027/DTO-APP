import 'package:flutter/material.dart';

/// Responsive scaling utility.
/// Base design width: 1920px (Full HD).
/// All sizes passed to [scale] are assumed to be at 1920px base.
///
/// Usage:
///   Responsive.scale(270, sw)  → sidebar width on any screen
///   Responsive.fontSize(14, sw) → font size on any screen
class Responsive {
  // ── Breakpoints ─────────────────────────────────────────────────────────
  static const double kSmall = 1100.0; // small laptop
  static const double kMedium = 1600.0; // standard desktop / full-HD
  static const double kLarge = 2200.0; // 2K / wide monitor
  static const double kXLarge = 3840.0; // 4K

  // Legacy names kept so existing code compiles
  static const double compactMax = kSmall;
  static const double regularMax = kMedium;
  static const double wideMax = kLarge;
  static const double ultraMax = kXLarge;

  // ── Category helpers ───────────────────────────────────────────────────
  static bool isCompact(double w) => w < kSmall;
  static bool isRegular(double w) => w >= kSmall && w < kMedium;
  static bool isWide(double w) => w >= kMedium && w < kLarge;
  static bool isUltra(double w) => w >= kLarge && w < kXLarge;
  static bool isGiant(double w) => w >= kXLarge;

  // ── Core scale factor ──────────────────────────────────────────────────
  /// Returns how much to multiply a 1920-based size to fit [screenWidth].
  /// Clamped so the UI never becomes tiny on small screens or comically
  /// large on TV screens.
  static double scaleFactor(double screenWidth) {
    const base = 1920.0;
    final raw = screenWidth / base;
    // Allow natural scaling from 0.65× (900 px) up to 2.5× (4800 px)
    return raw.clamp(0.65, 2.5);
  }

  /// Scale any pixel dimension (width, height, radius, icon size…).
  static double scale(double size, double screenWidth) {
    return size * scaleFactor(screenWidth);
  }

  /// Scale a font size.  Clamped a bit tighter than raw sizes so text
  /// stays readable on very large or very small screens.
  static double fontSize(double base, double screenWidth) {
    final f = scaleFactor(screenWidth);
    // Keep fonts between 85 % and 160 % of the base size.
    return (base * f).clamp(base * 0.85, base * 1.6);
  }

  // ── Convenience helpers ─────────────────────────────────────────────────
  static double padding(double w) {
    if (isCompact(w)) return 20;
    if (isRegular(w)) return 28;
    if (isWide(w)) return 36;
    if (isUltra(w)) return 44;
    return 52;
  }

  static double cardGap(double w) {
    if (isCompact(w)) return 14;
    if (isRegular(w)) return 18;
    if (isWide(w)) return 22;
    if (isUltra(w)) return 26;
    return 30;
  }

  static double tableCellFont(double w) {
    if (isCompact(w)) return 10;
    if (isRegular(w)) return 11;
    if (isWide(w)) return 12;
    if (isUltra(w)) return 13;
    return 15;
  }

  static double headingScale(double w) {
    if (isCompact(w)) return 0.9;
    if (isRegular(w)) return 1.0;
    if (isWide(w)) return 1.1;
    if (isUltra(w)) return 1.2;
    return 1.35;
  }

  static double chipScale(double w) => headingScale(w);

  static int formColumns(double w) {
    if (isCompact(w)) return 1;
    if (isRegular(w)) return 2;
    if (isWide(w)) return 3;
    return 4;
  }

  static double summaryPanelWidth(double w) {
    if (isCompact(w)) return 320;
    if (isRegular(w)) return 360;
    if (isWide(w)) return 400;
    if (isUltra(w)) return 460;
    return 540;
  }

  static bool showSidebar(double w) => w >= 800;

  /// Convenience: responsive EdgeInsets
  static EdgeInsets insets(
    double sw, {
    double all = 0,
    double? horizontal,
    double? vertical,
    double? top,
    double? bottom,
    double? left,
    double? right,
  }) {
    final f = scaleFactor(sw);
    return EdgeInsets.only(
      top: ((top ?? vertical ?? all) * f),
      bottom: ((bottom ?? vertical ?? all) * f),
      left: ((left ?? horizontal ?? all) * f),
      right: ((right ?? horizontal ?? all) * f),
    );
  }

  /// Responsive TextStyle (scales fontSize only)
  static TextStyle textStyle(BuildContext ctx, TextStyle base, {double? size}) {
    final sw = MediaQuery.of(ctx).size.width;
    final fs = size ?? base.fontSize ?? 14.0;
    return base.copyWith(fontSize: fontSize(fs, sw));
  }
}
