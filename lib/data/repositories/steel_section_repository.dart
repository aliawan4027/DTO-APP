import '../../domain/steel/steel_section.dart';

/// Abstract repository for steel sections master data
abstract class SteelSectionRepository {
  /// Watch all steel sections
  Stream<List<SteelSection>> watchAll();

  /// Get one section by designation
  Future<SteelSection?> getByDesignation(String designation);

  /// Upsert section
  Future<void> upsert(SteelSection section);

  /// Delete section by designation
  Future<void> delete(String designation);
}
