/// Utility to parse fractions like "9/5" or decimal numbers
class FractionParser {
  /// Parse a string that can be:
  /// - A decimal number: "1.8" → 1.8
  /// - A fraction: "9/5" → 1.8
  /// - Invalid → null
  static double? parse(String input) {
    if (input.trim().isEmpty) return null;

    final trimmed = input.trim();

    // Check if it's a fraction
    if (trimmed.contains('/')) {
      final parts = trimmed.split('/');
      if (parts.length != 2) return null;

      final numerator = double.tryParse(parts[0].trim());
      final denominator = double.tryParse(parts[1].trim());

      if (numerator == null || denominator == null || denominator == 0) {
        return null;
      }

      return numerator / denominator;
    }

    // Try parsing as decimal
    return double.tryParse(trimmed);
  }

  /// Format a double back to string with specified decimals
  static String format(double value, {int decimals = 2}) {
    return value.toStringAsFixed(decimals);
  }

  /// Check if a string contains a fraction pattern
  static bool isFraction(String input) {
    return input.trim().contains('/');
  }
}
