import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

/// Theme mode state provider - DEFAULT TO DARK MODE
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, bool>((ref) {
  return ThemeModeNotifier();
});

/// Theme mode notifier - manages light/dark mode state
class ThemeModeNotifier extends StateNotifier<bool> {
  ThemeModeNotifier() : super(true) {
    // Start with true (dark mode)
    _loadThemeMode();
  }

  /// Load theme mode from shared preferences
  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark =
          prefs.getBool('isDarkMode') ?? true; // Default to dark mode
      state = isDark;
    } catch (e) {
      // Default to dark mode on error
      state = true;
    }
  }

  /// Toggle theme mode and persist to shared preferences
  Future<void> toggleTheme() async {
    state = !state;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', state);
    } catch (e) {
      // Ignore persistence errors
    }
  }

  /// Set theme mode explicitly
  Future<void> setDarkMode(bool isDark) async {
    state = isDark;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', isDark);
    } catch (e) {
      // Ignore persistence errors
    }
  }
}

/// User-selected application accent. ThemeData is rebuilt at the app root.
final appAccentColorProvider =
    StateNotifierProvider.family<AppAccentColorNotifier, String, String>((
      ref,
      userKey,
    ) {
      return AppAccentColorNotifier(userKey);
    });

class AppAccentColorNotifier extends StateNotifier<String> {
  final String _userKey;

  AppAccentColorNotifier(this._userKey) : super('blue') {
    _load();
  }

  static const schemes = <String, Color>{
    'blue': Color(0xFF1C75BC),
    'teal': Color(0xFF0F8B8D),
    'purple': Color(0xFF7653C5),
    'green': Color(0xFF388E5B),
    'orange': Color(0xFFDD7A24),
  };

  static const labels = <String, String>{
    'blue': 'Ocean blue',
    'teal': 'Teal',
    'purple': 'Purple',
    'green': 'Green',
    'orange': 'Orange',
  };

  Color get color => schemes[state] ?? schemes['blue']!;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('appAccentScheme_$_userKey');
      if (saved != null && schemes.containsKey(saved)) state = saved;
    } catch (_) {
      // Keep the default accent when local preferences are unavailable.
    }
  }

  Future<void> setScheme(String scheme) async {
    if (!schemes.containsKey(scheme)) return;
    state = scheme;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('appAccentScheme_$_userKey', scheme);
    } catch (_) {
      // The current session still uses the selected accent.
    }
  }
}
