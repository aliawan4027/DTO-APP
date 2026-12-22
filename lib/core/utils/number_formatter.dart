/// Centralized number formatting utilities
/// Rules:
/// - Max 2 decimal places
/// - Trailing zeros removed: 144.00 → 144, 34.50 → 34.5
/// - 34.6778 → 34.68
class NumberFormatter {
  /// Smart format: 2dp max, trailing zeros removed
  static String fmt(dynamic value) {
    if (value == null) return '-';
    if (value == '-' || value == 'CHECK') return value.toString();

    double num;
    if (value is String) {
      final parsed = double.tryParse(value.replaceAll(RegExp(r'[\$,]'), ''));
      if (parsed == null) return value;
      num = parsed;
    } else if (value is int) {
      return value.toString(); // integers: no decimals needed
    } else if (value is double) {
      num = value;
    } else {
      return value.toString();
    }

    // Round to 2 decimal places
    final rounded = double.parse(num.toStringAsFixed(2));

    // If whole number, show without decimals
    if (rounded == rounded.truncate()) {
      return rounded.toInt().toString();
    }

    // Otherwise show up to 2dp, stripping trailing zeros
    final str = rounded.toStringAsFixed(2);
    // Remove trailing zero after decimal: "34.50" → "34.5"
    if (str.contains('.')) {
      return str.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    }
    return str;
  }

  /// Currency format: always 2dp, strip trailing zeros, add $ prefix
  static String currency(dynamic value) {
    if (value == null) return '\$0';

    double num;
    if (value is String) {
      num = double.tryParse(value.replaceAll(RegExp(r'[\$,]'), '')) ?? 0;
    } else if (value is int) {
      num = value.toDouble();
    } else if (value is double) {
      num = value;
    } else {
      return '\$0';
    }

    final rounded = double.parse(num.toStringAsFixed(2));

    // Format with comma separators
    final intPart = rounded.truncate();
    final decPart = (rounded - intPart);

    final intStr = intPart.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );

    if (decPart == 0) {
      return '\$$intStr';
    }

    final decStr = rounded.toStringAsFixed(2).split('.')[1];
    // Strip trailing zeros from decimals
    final cleanDec = decStr.replaceAll(RegExp(r'0+$'), '');
    if (cleanDec.isEmpty) return '\$$intStr';
    return '\$$intStr.$cleanDec';
  }

  /// Just round double to 2dp (for calculations)
  static double round2(double value) {
    return double.parse(value.toStringAsFixed(2));
  }
}
