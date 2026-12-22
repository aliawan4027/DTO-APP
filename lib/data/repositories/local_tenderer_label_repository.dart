import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'tenderer_label_repository.dart';

/// Local implementation of TendererLabelRepository using SharedPreferences
/// This will be replaced by Firebase implementation later
class LocalTendererLabelRepository implements TendererLabelRepository {
  static const String _labelsKey = 'tenderer_labels';

  List<String>? _cachedLabels;
  final _labelsController = StreamController<List<String>>.broadcast();

  @override
  Future<List<String>> listLabels() async {
    if (_cachedLabels != null) {
      return List.from(_cachedLabels!);
    }

    final prefs = await SharedPreferences.getInstance();
    final labelsJson = prefs.getString(_labelsKey);

    if (labelsJson == null) {
      // Seed with default labels
      _cachedLabels = [
        'ADCO Constructions',
        'Grindleys',
        'Kane Constructions',
        'Prime Projects',
        'Calida Projects',
        'Fugen Constructions',
        'Rohrig',
        'Buildcorp',
        'Decode Sydney',
        'Grindley',
        'Cowyn',
        'FAL',
        'Reitsma',
        'Urban Core',
      ];
      await _saveLabels(_cachedLabels!);
      return List.from(_cachedLabels!);
    }

    final List<dynamic> labelsList = json.decode(labelsJson);
    _cachedLabels = labelsList.cast<String>();

    return List.from(_cachedLabels!);
  }

  @override
  Future<void> addLabel(String label) async {
    final labels = await listLabels();

    final trimmedLabel = label.trim();
    if (trimmedLabel.isEmpty) {
      throw Exception('Label cannot be empty');
    }

    if (labels.any((l) => l.toLowerCase() == trimmedLabel.toLowerCase())) {
      throw Exception('Label already exists');
    }

    labels.add(trimmedLabel);
    labels.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    await _saveLabels(labels);
  }

  @override
  Future<void> deleteLabel(String label) async {
    final labels = await listLabels();
    labels.removeWhere((l) => l.toLowerCase() == label.toLowerCase());
    await _saveLabels(labels);
  }

  @override
  Future<bool> labelExists(String label) async {
    final labels = await listLabels();
    return labels.any((l) => l.toLowerCase() == label.trim().toLowerCase());
  }

  @override
  Stream<List<String>> watchLabels() {
    // Load initial data
    listLabels().then((labels) {
      _labelsController.add(labels);
    });

    return _labelsController.stream;
  }

  Future<void> _saveLabels(List<String> labels) async {
    _cachedLabels = labels;
    final prefs = await SharedPreferences.getInstance();
    final labelsJson = json.encode(labels);
    await prefs.setString(_labelsKey, labelsJson);

    // Notify stream listeners
    _labelsController.add(List.from(labels));
  }

  /// Clear all labels (for testing)
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_labelsKey);
    _cachedLabels = null;
    _labelsController.add([]);
  }

  void dispose() {
    _labelsController.close();
  }
}
