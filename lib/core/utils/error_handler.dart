import 'dart:developer' as developer;

import 'package:flutter/material.dart';

/// Custom error handler that filters out non-critical accessibility warnings
class ErrorHandler {
  static void setup() {
    // Intercept error messages to filter accessibility warnings
    FlutterError.onError = (FlutterErrorDetails details) {
      final message = details.exceptionAsString();

      // Suppress accessibility tree warnings - they're non-critical
      if (message.contains('Failed to update ui::AXTree') ||
          message.contains('accessibility_bridge')) {
        developer.log(
          'Accessibility warning (suppressed): ${details.exceptionAsString()}',
          name: 'AccessibilityWarning',
          level: 500, // Info level
        );
        return; // Don't propagate
      }

      // Log other errors normally
      developer.log(
        details.exceptionAsString(),
        stackTrace: details.stack,
        name: 'FlutterError',
        level: 1000,
      );

      FlutterError.presentError(details);
    };
  }
}
