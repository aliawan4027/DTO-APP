import '../../domain/purlin/purlin_section.dart';

/// Abstract repository for purlin sections master data
abstract class PurlinSectionRepository {
  /// Watch all purlin sections
  Stream<List<PurlinSection>> watchAll();

  /// Get a specific section by designation
  Future<PurlinSection?> getByDesignation(String designation);

  /// Add or update a section
  Future<void> upsert(PurlinSection section);

  /// Delete a section
  Future<void> delete(String designation);
}
