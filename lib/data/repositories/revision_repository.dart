import '../models/project_revision.dart';

/// Abstract repository for project revisions
abstract class RevisionRepository {
  /// Load revision metadata without loading the calculator snapshot rows.
  ///
  /// Keeping the revision list separate from its snapshots makes opening the
  /// revision picker lightweight. Snapshot data is read only when a revision
  /// is accepted.
  Future<List<ProjectRevision>> listRevisions(String projectKey);

  /// Get a specific revision
  Future<ProjectRevision?> getRevision(String projectKey, String revision);

  /// Capture the current project document data and calculator rows.
  Future<Map<String, dynamic>> captureSnapshot({
    required String projectKey,
    required Map<String, dynamic> projectData,
  });

  /// Replace calculator collections with the rows stored in a revision.
  Future<void> restoreSnapshot(
    String projectKey,
    Map<String, dynamic> snapshot,
  );

  /// Create a new revision
  Future<ProjectRevision> createRevision({
    required String projectKey,
    required String revision,
    required String displayId,
    required String editedBy,
    required String editorName,
    required double localPrice,
    required double osPrice,
    required double hrs,
    required double crs,
    required double ratePerTon,
    required double zp,
    required double hdg,
    required Map<String, dynamic> changes,
    required Map<String, dynamic> snapshot,
  });

  /// Set a revision as current/accepted
  Future<void> setAcceptedRevision(String projectKey, String revision);

  /// Get the next revision letter (A -> B -> C ... -> Z)
  String getNextRevision(String current);
}
