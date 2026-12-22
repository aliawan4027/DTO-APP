import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../domain/purlin/purlin_section.dart';
import 'purlin_section_repository.dart';

/// Local in-memory implementation of PurlinSectionRepository with JSON persistence
class LocalPurlinSectionRepository implements PurlinSectionRepository {
  final _sections = <String, PurlinSection>{};
  final _controller = StreamController<List<PurlinSection>>.broadcast();

  late Directory _appDocDir;
  late File _sectionsFile;
  bool _initialized = false;

  LocalPurlinSectionRepository() {
    _initializeAsync();
  }

  void _initializeAsync() {
    getApplicationDocumentsDirectory().then((dir) {
      _appDocDir = dir;
      _sectionsFile = File('${_appDocDir.path}/purlin_sections.json');
      _loadFromFile()
          .then((_) {
            if (_sections.isEmpty) {
              _initDefaultSections();
              _saveToFile();
            }
            _initialized = true;
          })
          .catchError((e) {
            print('Error loading purlin sections: $e');
            _initDefaultSections();
            _initialized = true;
          });
    });
  }

  Future<void> _loadFromFile() async {
    try {
      if (await _sectionsFile.exists()) {
        final content = await _sectionsFile.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        for (final entry in json.entries) {
          final section = PurlinSection.fromMap(
            entry.value as Map<String, dynamic>,
          );
          _sections[section.designation] = section;
        }
      }
    } catch (e) {
      print('Error loading purlin sections from file: $e');
    }
  }

  Future<void> _saveToFile() async {
    try {
      final json = <String, dynamic>{};
      for (final section in _sections.values) {
        json[section.designation] = section.toMap();
      }
      await _sectionsFile.writeAsString(jsonEncode(json));
    } catch (e) {
      print('Error saving purlin sections: $e');
    }
  }

  void _initDefaultSections() {
    final defaults = [
      PurlinSection(designation: '20019C', kgPerM: 3.5, supplyRatePerM: 8.50),
      PurlinSection(designation: '20019Z', kgPerM: 3.8, supplyRatePerM: 9.20),
      PurlinSection(designation: '25019Z', kgPerM: 6.5, supplyRatePerM: 12.987),
      PurlinSection(designation: '25024Z', kgPerM: 8.2, supplyRatePerM: 15.50),
      PurlinSection(designation: '25015C', kgPerM: 4.2, supplyRatePerM: 10.20),
      PurlinSection(designation: '200B', kgPerM: 5.1, supplyRatePerM: 11.00),
      PurlinSection(designation: '250B', kgPerM: 6.8, supplyRatePerM: 13.50),
    ];

    for (final section in defaults) {
      _sections[section.designation] = section;
    }

    _notifyChanges();
  }

  @override
  Stream<List<PurlinSection>> watchAll() async* {
    while (!_initialized) {
      await Future.delayed(const Duration(milliseconds: 50));
    }

    yield _sections.values.toList();
    yield* _controller.stream;
  }

  @override
  Future<PurlinSection?> getByDesignation(String designation) async {
    return _sections[designation];
  }

  @override
  Future<void> upsert(PurlinSection section) async {
    _sections[section.designation] = section;
    await _saveToFile();
    _notifyChanges();
  }

  @override
  Future<void> delete(String designation) async {
    _sections.remove(designation);
    await _saveToFile();
    _notifyChanges();
  }

  void _notifyChanges() {
    _controller.add(_sections.values.toList());
  }

  void dispose() {
    _controller.close();
  }
}
