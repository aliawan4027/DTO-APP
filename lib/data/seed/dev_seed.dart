import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Development seed data
/// NOTE: This is a placeholder for development only
/// Real authentication will come from Firebase
/// Admin credentials are NEVER displayed in the UI
class DevSeed {
  // Default admin account - only defined here, never shown to users
  static const String defaultAdminUsername = 'admin';
  static const String defaultAdminPassword = 'admin123';
  static const String defaultAdminId = 'seed_admin_001';

  /// Get the salted SHA-256 hash for the default admin password
  static String getAdminPasswordHash() {
    final bytes = utf8.encode(defaultAdminPassword + defaultAdminId);
    return sha256.convert(bytes).toString();
  }
}
