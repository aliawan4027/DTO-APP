import 'package:intl/intl.dart';

/// Format commercial values as whole Australian dollars, always rounding up.
String formatCurrency(double? value) {
  if (value == null || value == 0) return '-';
  final formatter = NumberFormat.currency(
    symbol: 'AUD ',
    decimalDigits: 0,
    locale: 'en_AU',
  );
  return formatter.format(value.ceil());
}

/// Format number with commas
String formatNumber(double? value) {
  if (value == null || value == 0) return '-';
  final formatter = NumberFormat('#,##0.##', 'en_IN');
  return formatter.format(value);
}

/// Format date
String formatDate(DateTime? date) {
  if (date == null) return '-';
  return DateFormat('dd MMM yyyy').format(date);
}

/// Format date and time
String formatDateTime(DateTime? date) {
  if (date == null) return '-';
  return DateFormat('dd MMM yyyy, hh:mm a').format(date);
}

/// Format relative time (e.g., "2 min ago")
String formatRelativeTime(DateTime dateTime) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (difference.inSeconds < 60) {
    return 'Just now';
  } else if (difference.inMinutes < 60) {
    return '${difference.inMinutes} min ago';
  } else if (difference.inHours < 24) {
    return '${difference.inHours} hr ago';
  } else if (difference.inDays < 7) {
    return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
  } else if (difference.inDays < 30) {
    final weeks = (difference.inDays / 7).floor();
    return '$weeks week${weeks > 1 ? 's' : ''} ago';
  } else if (difference.inDays < 365) {
    final months = (difference.inDays / 30).floor();
    return '$months month${months > 1 ? 's' : ''} ago';
  } else {
    final years = (difference.inDays / 365).floor();
    return '$years year${years > 1 ? 's' : ''} ago';
  }
}

/// Format field value for display
String formatFieldValue(dynamic value) {
  if (value == null) return '-';
  if (value is String && value.isEmpty) return '-';
  if (value is List && value.isEmpty) return '-';
  if (value is List) return value.join(', ');
  return value.toString();
}

/// Get initials from name (for avatars)
String getInitials(String name) {
  if (name.isEmpty) return '?';

  final parts = name.trim().split(' ');
  if (parts.length >= 2) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  return name.substring(0, 1).toUpperCase();
}

/// Truncate text with ellipsis
String truncateText(String text, int maxLength) {
  if (text.length <= maxLength) return text;
  return '${text.substring(0, maxLength)}...';
}

/// Calculate delta percentage
String formatDelta(double? oldValue, double? newValue) {
  if (oldValue == null || newValue == null || oldValue == 0) return '';

  final delta = newValue - oldValue;
  final percentage = (delta / oldValue) * 100;
  final sign = percentage > 0 ? '+' : '';

  return '$sign${percentage.toStringAsFixed(1)}%';
}

/// Format delta with arrow
String formatDeltaWithArrow(double? oldValue, double? newValue) {
  if (oldValue == null || newValue == null) return '';

  final delta = newValue - oldValue;
  if (delta == 0) return '→ No change';

  final arrow = delta > 0 ? '↑' : '↓';
  final sign = delta > 0 ? '+' : '';

  return '$arrow $sign${formatCurrency(delta.abs())}';
}
