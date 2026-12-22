class Validators {
  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username is required';
    }

    final trimmed = value.trim();
    if (trimmed.length < 3 || trimmed.length > 30) {
      return 'Username must be between 3 and 30 characters';
    }

    final regex = RegExp(r'^[a-zA-Z0-9._]+$');
    if (!regex.hasMatch(trimmed)) {
      return 'Username can only contain letters, numbers, dots and underscores';
    }

    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }

    if (!value.contains(RegExp(r'[a-zA-Z]'))) {
      return 'Password must contain at least one letter';
    }

    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain at least one number';
    }

    return null;
  }

  static String? confirmPassword(String? value, String? password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != password) {
      return 'Passwords do not match';
    }

    return null;
  }

  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }
}

class PasswordStrength {
  static const int weak = 0;
  static const int medium = 1;
  static const int strong = 2;

  static int calculate(String password) {
    if (password.length < 8) return weak;

    int score = 0;

    // Length bonus
    if (password.length >= 12) score++;

    // Contains uppercase
    if (password.contains(RegExp(r'[A-Z]'))) score++;

    // Contains lowercase
    if (password.contains(RegExp(r'[a-z]'))) score++;

    // Contains number
    if (password.contains(RegExp(r'[0-9]'))) score++;

    // Contains special character
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) score++;

    if (score <= 2) return weak;
    if (score <= 4) return medium;
    return strong;
  }

  static String getLabel(int strength) {
    switch (strength) {
      case weak:
        return 'Weak';
      case medium:
        return 'Medium';
      case strong:
        return 'Strong';
      default:
        return 'Weak';
    }
  }
}
