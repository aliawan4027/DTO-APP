import 'package:flutter/material.dart';
import '../utils/responsive.dart';

/// Responsive wrapper that automatically scales child based on screen size
/// Usage: Wrap any widget to make it responsive
///
/// Example:
/// ```dart
/// ResponsiveWrapper(
///   child: Container(width: 400, height: 300, child: ...),
/// )
/// ```
/// On larger screens, container will scale proportionally
class ResponsiveWrapper extends StatelessWidget {
  final Widget child;
  final bool enableScaling;

  const ResponsiveWrapper({
    super.key,
    required this.child,
    this.enableScaling = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enableScaling) return child;

    final screenWidth = MediaQuery.of(context).size.width;
    final scaleFactor = Responsive.scaleFactor(screenWidth);

    // For screens close to base size (1920), no transform needed
    if ((scaleFactor - 1.0).abs() < 0.05) {
      return child;
    }

    // Apply scaling transform
    return Transform.scale(
      scale: scaleFactor,
      alignment: Alignment.topLeft,
      child: child,
    );
  }
}

/// Responsive text that scales font size based on screen
class ResponsiveText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const ResponsiveText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final baseStyle = style ?? Theme.of(context).textTheme.bodyMedium!;
    final baseFontSize = baseStyle.fontSize ?? 14.0;

    return Text(
      text,
      style: baseStyle.copyWith(
        fontSize: Responsive.fontSize(baseFontSize, screenWidth),
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Responsive SizedBox with scaled dimensions
class ResponsiveBox extends StatelessWidget {
  final double? width;
  final double? height;
  final Widget? child;

  const ResponsiveBox({super.key, this.width, this.height, this.child});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final factor = Responsive.scaleFactor(screenWidth);

    return SizedBox(
      width: width != null ? width! * factor : null,
      height: height != null ? height! * factor : null,
      child: child,
    );
  }
}

/// Responsive padding
class ResponsivePadding extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const ResponsivePadding({
    super.key,
    required this.child,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final factor = Responsive.scaleFactor(screenWidth);

    return Padding(padding: padding * factor, child: child);
  }
}
