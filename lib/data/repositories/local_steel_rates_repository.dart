import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../domain/steel/steel_rates.dart';
import 'steel_rates_repository.dart';

/// Local in-memory implementation of SteelRatesRepository with JSON persistence
class LocalSteelRatesRepository implements SteelRatesRepository {
  final _defaults = SteelRates();
  final _overrides =
      <String, Map<String, dynamic>>{}; // projectKey -> overrides
  final _controller = StreamController<Map<String, SteelRates>>.broadcast();

  late Directory _appDocDir;
  late File _ratesFile;
  bool _initialized = false;

  LocalSteelRatesRepository() {
    _initializeAsync();
  }

  void _initializeAsync() {
    getApplicationDocumentsDirectory().then((dir) {
      _appDocDir = dir;
      _ratesFile = File('${_appDocDir.path}/steel_rates.json');
      _loadFromFile()
          .then((_) {
            _initialized = true;
            _notifyChanges();
          })
          .catchError((e) {
            print('Error loading rates: $e');
            _initialized = true;
            _notifyChanges();
          });
    });
  }

  /// Load rates from JSON file
  Future<void> _loadFromFile() async {
    try {
      if (await _ratesFile.exists()) {
        final content = await _ratesFile.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        for (final entry in json.entries) {
          _overrides[entry.key] = entry.value as Map<String, dynamic>;
        }
      }
    } catch (e) {
      print('Error loading steel rates from file: $e');
    }
  }

  /// Save rates to JSON file
  Future<void> _saveToFile() async {
    try {
      await _ratesFile.writeAsString(jsonEncode(_overrides));
    } catch (e) {
      print('Error saving steel rates: $e');
    }
  }

  @override
  Stream<SteelRates> watchFor(String projectKey) async* {
    // Wait for initialization
    while (!_initialized) {
      await Future.delayed(const Duration(milliseconds: 50));
    }

    // Yield current value first
    yield _getMergedRates(projectKey);

    // Then stream updates
    yield* _controller.stream.map(
      (allRates) => allRates[projectKey] ?? _defaults,
    );
  }

  @override
  Future<void> setOverrides({
    required String projectKey,
    required Map<String, dynamic> overrides,
  }) async {
    _overrides[projectKey] = overrides;
    await _saveToFile();
    _notifyChanges();
  }

  @override
  Future<void> clearOverrides(String projectKey) async {
    _overrides.remove(projectKey);
    await _saveToFile();
    _notifyChanges();
  }

  @override
  Future<SteelRates> getDefaults() async => _defaults;

  @override
  Future<void> setDefaults(SteelRates rates) async {
    // Not implemented for local
  }

  /// Merge defaults with project overrides
  SteelRates _getMergedRates(String projectKey) {
    final projectOverrides = _overrides[projectKey];
    if (projectOverrides == null) return _defaults;

    // Apply overrides to defaults
    return _defaults.copyWith(
      weldAllowance:
          projectOverrides['weldAllowance'] ?? _defaults.weldAllowance,
      bolts: projectOverrides['bolts'] ?? _defaults.bolts,
      processing: projectOverrides['processing'] ?? _defaults.processing,
      fabricationHours:
          projectOverrides['fabricationHours'] ?? _defaults.fabricationHours,
      fabricationRate:
          projectOverrides['fabricationRate'] ?? _defaults.fabricationRate,
      coat1: projectOverrides['coat1'] ?? _defaults.coat1,
      coat2: projectOverrides['coat2'] ?? _defaults.coat2,
      coat3: projectOverrides['coat3'] ?? _defaults.coat3,
      galvShort: projectOverrides['galvShort'] ?? _defaults.galvShort,
      galvLong: projectOverrides['galvLong'] ?? _defaults.galvLong,
      indirect: projectOverrides['indirect'] ?? _defaults.indirect,
      loadSize: projectOverrides['loadSize'] ?? _defaults.loadSize,
      delivery: projectOverrides['delivery'] ?? _defaults.delivery,
      painterTransport:
          projectOverrides['painterTransport'] ?? _defaults.painterTransport,
      installation: projectOverrides['installation'] ?? _defaults.installation,
      profit: projectOverrides['profit'] ?? _defaults.profit,
      waste: projectOverrides['waste'] ?? _defaults.waste,
      weldingTest: projectOverrides['weldingTest'] ?? _defaults.weldingTest,
      weldingVisits:
          projectOverrides['weldingVisits'] ?? _defaults.weldingVisits,
      touchup: projectOverrides['touchup'] ?? _defaults.touchup,
      handling: projectOverrides['handling'] ?? _defaults.handling,
      handlingPerTonne:
          projectOverrides['handlingPerTonne'] ?? _defaults.handlingPerTonne,
      cranage: projectOverrides['cranage'] ?? _defaults.cranage,
      storage: projectOverrides['storage'] ?? _defaults.storage,
      weldRate: projectOverrides['weldRate'] ?? _defaults.weldRate,
      offshoreFabrication:
          projectOverrides['offshoreFabrication'] ??
          _defaults.offshoreFabrication,
      manualExtraComponents:
          projectOverrides['manualExtraComponents'] ??
          _defaults.manualExtraComponents,
    );
  }

  void _notifyChanges() {
    // Build map of all known projects + defaults
    final allRates = <String, SteelRates>{};
    for (final projectKey in _overrides.keys) {
      allRates[projectKey] = _getMergedRates(projectKey);
    }
    _controller.add(allRates);
  }

  void dispose() {
    _controller.close();
  }
}
