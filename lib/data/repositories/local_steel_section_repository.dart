import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/steel/steel_section.dart';
import 'steel_section_repository.dart';

/// Local in-memory implementation of SteelSectionRepository with JSON persistence
class LocalSteelSectionRepository implements SteelSectionRepository {
  final _sections = <String, SteelSection>{}; // designation -> section
  final _controller = StreamController<List<SteelSection>>.broadcast();

  late Directory _appDocDir;
  late File _sectionsFile;
  bool _initialized = false;

  LocalSteelSectionRepository() {
    _initializeAsync();
  }

  void _initializeAsync() {
    getApplicationDocumentsDirectory().then((dir) {
      _appDocDir = dir;
      _sectionsFile = File('${_appDocDir.path}/steel_sections.json');
      _loadFromFile()
          .then((_) {
            if (_sections.isEmpty) {
              // Try loading from Excel first
              _loadFromExcel()
                  .then((loaded) {
                    if (!loaded) {
                      _initDefaultSections();
                    }
                    _saveToFile();
                    _initialized = true;
                  })
                  .catchError((e) {
                    print('Error loading from Excel: $e');
                    _initDefaultSections();
                    _saveToFile();
                    _initialized = true;
                  });
            } else {
              _initialized = true;
            }
          })
          .catchError((e) {
            print('Error loading sections: $e');
            // Try loading from Excel
            _loadFromExcel()
                .then((loaded) {
                  if (!loaded) {
                    _initDefaultSections();
                  }
                  _initialized = true;
                })
                .catchError((e2) {
                  print('Error loading from Excel: $e2');
                  _initDefaultSections();
                  _initialized = true;
                });
          });
    });
  }

  /// Load sections from JSON file
  Future<void> _loadFromFile() async {
    try {
      if (await _sectionsFile.exists()) {
        final content = await _sectionsFile.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        for (final entry in json.entries) {
          final section = SteelSection.fromMap(
            entry.value as Map<String, dynamic>,
          );
          _sections[section.designation] = section;
        }
      }
    } catch (e) {
      print('Error loading steel sections from file: $e');
    }
  }

  /// Save sections to JSON file
  Future<void> _saveToFile() async {
    try {
      final json = <String, dynamic>{};
      for (final section in _sections.values) {
        json[section.designation] = section.toMap();
      }
      await _sectionsFile.writeAsString(jsonEncode(json));
    } catch (e) {
      print('Error saving steel sections: $e');
    }
  }

  /// Load sections from Excel file
  Future<bool> _loadFromExcel() async {
    try {
      // Try to load from assets in the docs/source_data folder
      final ByteData data = await rootBundle.load(
        'docs/source_data/SteelSection.xlsx',
      );
      final bytes = data.buffer.asUint8List();
      final excel = Excel.decodeBytes(bytes);

      // Get the first sheet
      final sheet = excel.tables.values.firstOrNull;

      if (sheet == null) return false;

      int loadedCount = 0;
      int skippedCount = 0;

      print('📊 Excel file loaded. Total rows: ${sheet.maxRows}');

      // Skip header row (row 0), start from row 1
      for (int rowIndex = 1; rowIndex < sheet.maxRows; rowIndex++) {
        final row = sheet.rows[rowIndex];

        // Skip empty rows
        if (row.isEmpty || row[0]?.value == null) {
          skippedCount++;
          continue;
        }

        try {
          // Extract values from columns based on actual Excel structure:
          // Col 0 = Designation, Col 1 = Kg/m, Col 2 = Area/m
          // Col 9 = Rate/Tonne, Col 10 = Material Type
          final designation = row[0]?.value?.toString().trim() ?? '';
          final kgPerM = _parseDouble(row[1]?.value);
          final areaPerM = _parseDouble(row[2]?.value);

          // Material type is in column 10 (last column in most cases)
          String matType = 'BHP'; // default
          if (row.length > 10) {
            final matTypeValue = row[10]?.value?.toString().trim();
            if (matTypeValue != null && matTypeValue.isNotEmpty) {
              matType = matTypeValue;
            }
          }

          // Rate is in column 9
          double ratePerTonne = 1836.0; // default
          if (row.length > 9) {
            final rate = _parseDouble(row[9]?.value);
            if (rate != null && rate > 100 && rate < 10000) {
              ratePerTonne = rate;
            }
          }

          if (designation.isEmpty || kgPerM == null || areaPerM == null) {
            skippedCount++;
            continue; // Skip invalid rows
          }

          final section = SteelSection(
            designation: designation,
            kgPerM: kgPerM,
            areaPerM: areaPerM,
            matType: matType,
            ratePerTonne: ratePerTonne,
          );

          _sections[section.designation] = section;
          loadedCount++;
        } catch (e) {
          print('⚠️  Error parsing row $rowIndex: $e');
          skippedCount++;
          continue;
        }
      }

      print('✅ Successfully loaded $loadedCount steel sections from Excel');
      print('⚠️  Skipped $skippedCount rows (empty or invalid)');
      print('📦 Total sections in memory: ${_sections.length}');

      if (loadedCount > 0) {
        _notifyChanges();
        return true;
      }

      return false;
    } catch (e) {
      print('❌ Error loading Excel file: $e');
      return false;
    }
  }

  /// Helper to parse double values from Excel cells
  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleaned = value.trim();
      return double.tryParse(cleaned);
    }
    return null;
  }

  /// Initialize with default sections
  void _initDefaultSections() {
    final defaults = [
      SteelSection(
        designation: '150 UB 14',
        kgPerM: 14,
        areaPerM: 0.576,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '150 UB 18',
        kgPerM: 18,
        areaPerM: 0.584,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '180 UB 16',
        kgPerM: 16.1,
        areaPerM: 0.682,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '180 UB 18',
        kgPerM: 18.1,
        areaPerM: 0.685,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '180 UB 22',
        kgPerM: 22.2,
        areaPerM: 0.691,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '200 UB 18',
        kgPerM: 18.2,
        areaPerM: 0.764,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '200 UB 22',
        kgPerM: 22.3,
        areaPerM: 0.91,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '200 UB 25',
        kgPerM: 25.4,
        areaPerM: 0.912,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '200 UB 30',
        kgPerM: 29.8,
        areaPerM: 0.922,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '250 UB 26',
        kgPerM: 25.7,
        areaPerM: 0.961,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '360 UB 51',
        kgPerM: 50.7,
        areaPerM: 1.36,
        matType: 'BHP',
        ratePerTonne: 1836,
      ),
      SteelSection(
        designation: '100x100x6 EA',
        kgPerM: 12.28,
        areaPerM: 0.4,
        matType: 'BHP',
        ratePerTonne: 1944,
      ),
    ];

    for (final section in defaults) {
      _sections[section.designation] = section;
    }

    _notifyChanges();
  }

  @override
  Stream<List<SteelSection>> watchAll() async* {
    // Wait for initialization
    while (!_initialized) {
      await Future.delayed(const Duration(milliseconds: 50));
    }

    // Yield current value first
    yield _sections.values.toList();

    // Then stream updates
    yield* _controller.stream;
  }

  @override
  Future<SteelSection?> getByDesignation(String designation) async {
    return _sections[designation];
  }

  @override
  Future<void> upsert(SteelSection section) async {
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
