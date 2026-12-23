import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final appZoomProvider = StateNotifierProvider<AppZoomNotifier, double>(
  (ref) => AppZoomNotifier(),
);

class AppZoomNotifier extends StateNotifier<double> {
  static const minZoom = .1;
  static const maxZoom = 2.0;
  static const _key = 'applicationZoom';
  bool _changed = false;

  AppZoomNotifier() : super(1) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getDouble(_key);
      if (!_changed && saved != null && saved.isFinite) {
        state = saved.clamp(minZoom, maxZoom).toDouble();
      }
    } catch (_) {
      // Keep the default zoom when preferences are unavailable.
    }
  }

  Future<void> setZoom(double value) async {
    if (!value.isFinite) return;
    _changed = true;
    state = value.clamp(minZoom, maxZoom).toDouble();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_key, state);
    } catch (_) {
      // The current session still uses the selected zoom.
    }
  }
}
