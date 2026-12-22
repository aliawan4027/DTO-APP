import '../models/project_file.dart';

/// Abstract repository for project file attachments
abstract class FileRepository {
  /// Watch all files for a project
  Stream<List<ProjectFile>> watchFiles(String projectKey);

  /// Upload a file
  Future<ProjectFile> uploadFile({
    required String projectKey,
    required String fileName,
    required String localPath,
    required int sizeBytes,
    required String uploadedBy,
    required String uploaderName,
  });

  /// Delete a file
  Future<void> deleteFile(String id);

  /// Get file path for opening
  Future<String?> getFilePath(String id);
}
