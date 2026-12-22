import 'package:flutter/material.dart';
import '../../../data/models/project.dart';

/// StatusTint – single source of truth for all status-derived colours.
///
/// Values used (hex base):
///   Open                #64748B   slate
///   RFQ / Under Process #7C3AED   violet
///   Live                #2563EB   blue
///   Post Tender Rev     #EA580C   orange
///   On Hold             #0F766E   teal
///   Successful          #15803D   green
///   Unsuccessful        #D97706   amber
///
/// Derived shades:
///   cardBg    = base at 12% over white  (Color.alphaBlend → opaque, fast)
///   headerBg  = base at 18% over white
///   border    = base at 35%
///   leftBar   = base at 100%
///   hover     = base at 16%  (cardBg + ~4%)
///   shadow    = base at 18%
///   chipBg    = base at 100%  (white text; dark text only for Low size)
class StatusTint {
  final Color base;
  final Color cardBg;
  final Color headerBg;
  final Color borderColor;
  final Color leftBarColor;
  final Color hoverBg;
  final Color shadowColor;

  const StatusTint._({
    required this.base,
    required this.cardBg,
    required this.headerBg,
    required this.borderColor,
    required this.leftBarColor,
    required this.hoverBg,
    required this.shadowColor,
  });

  factory StatusTint.of(ProjectStatus status) {
    final base = _baseFor(status);
    return StatusTint._(
      base: base,
      cardBg: Color.alphaBlend(base.withValues(alpha: 0.12), Colors.white),
      headerBg: Color.alphaBlend(base.withValues(alpha: 0.18), Colors.white),
      borderColor: base.withValues(alpha: 0.35),
      leftBarColor: base,
      hoverBg: Color.alphaBlend(base.withValues(alpha: 0.16), Colors.white),
      shadowColor: base.withValues(alpha: 0.18),
    );
  }

  static Color _baseFor(ProjectStatus s) {
    switch (s) {
      case ProjectStatus.open:
        return const Color(0xFF64748B);
      case ProjectStatus.rfq:
        return const Color(0xFF7C3AED);
      case ProjectStatus.live:
        return const Color(0xFF2563EB);
      case ProjectStatus.postTenderRevision:
        return const Color(0xFFEA580C);
      case ProjectStatus.onHold:
        return const Color(0xFF0F766E);
      case ProjectStatus.successful:
        return const Color(0xFF15803D);
      case ProjectStatus.unsuccessful:
        return const Color(0xFFD97706);
    }
  }

  /// Chip decoration: solid base colour, white bold text
  BoxDecoration chipDecoration() =>
      BoxDecoration(color: base, borderRadius: BorderRadius.circular(4));

  TextStyle chipTextStyle([double fontSize = 11]) => TextStyle(
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: 0.2,
  );

  /// Field value box decoration inside expanded cards
  BoxDecoration fieldBoxDecoration() => BoxDecoration(
    color: Colors.white.withValues(alpha: 0.85),
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: base.withValues(alpha: 0.20), width: 1),
  );
}
