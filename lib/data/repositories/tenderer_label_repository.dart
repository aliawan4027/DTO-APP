/// Abstract repository for managing tenderer labels
/// Firebase implementation will replace LocalTendererLabelRepository later
abstract class TendererLabelRepository {
  /// Get all tenderer labels
  Future<List<String>> listLabels();

  /// Add a new label
  Future<void> addLabel(String label);

  /// Delete a label
  Future<void> deleteLabel(String label);

  /// Check if a label exists
  Future<bool> labelExists(String label);

  /// Stream of labels (for real-time updates)
  Stream<List<String>> watchLabels();
}
