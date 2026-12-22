import '../../domain/steel/steel_rates.dart';

/// Abstract repository for steel rates
abstract class SteelRatesRepository {
  /// Get merged rates for a project (global defaults + project overrides)
  Stream<SteelRates> watchFor(String projectKey);

  /// Set overrides for a project
  Future<void> setOverrides({
    required String projectKey,
    required Map<String, dynamic> overrides,
  });

  /// Clear all overrides for a project
  Future<void> clearOverrides(String projectKey);

  /// Get global default rates
  Future<SteelRates> getDefaults();

  /// Set global default rates
  Future<void> setDefaults(SteelRates rates);
}
