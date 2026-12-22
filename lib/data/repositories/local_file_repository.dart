import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/project_file.dart';
import 'file_repository.dart';

/// Local implementation of FileRepository
class LocalFileRepository implements FileRepository {
  static const String _filesKey = 'project_files';

  final _uuid = const Uuid();
  final _filesController =
      StreamController<Map<String, List<ProjectFile>>>.broadcast();
  Map<String, List<ProjectFile>>? _cachedFiles;

  Future<Map<String, List<ProjectFile>>> _loadFiles() async {
    if (_cachedFiles != null) {
      return Map.from(_cachedFiles!);
    }

    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_filesKey);

    if (json == null) {
      _cachedFiles = {};
      return {};
    }

    final Map<String, dynamic> data = jsonDecode(json);
    final result = <String, List<ProjectFile>>{};

    for (final entry in data.entries) {
      result[entry.key] = (entry.value as List)
          .map((f) => ProjectFile.fromJson(f as Map<String, dynamic>))
          .toList();
    }

    _cachedFiles = result;
    return Map.from(result);
  }

  Future<void> _saveFiles(Map<String, List<ProjectFile>> files) async {
    _cachedFiles = files;
    final prefs = await SharedPreferences.getInstance();

    final Map<String, dynamic> data = {};
    for (final entry in files.entries) {
      data[entry.key] = entry.value.map((f) => f.toJson()).toList();
    }

    await prefs.setString(_filesKey, jsonEncode(data));
    _filesController.add(Map.from(files));
  }

  @override
  Stream<List<ProjectFile>> watchFiles(String projectKey) {
    _loadFiles().then((files) {
      _filesController.add(files);
    });

    return _filesController.stream.map((allFiles) {
      final fileList = allFiles[projectKey] ?? [];
      // Sort by upload date descending
      fileList.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
      return fileList;
    });
  }

  @override
  Future<ProjectFile> uploadFile({
    required String projectKey,
    required String fileName,
    required String localPath,
    required int sizeBytes,
    required String uploadedBy,
    required String uploaderName,
  }) async {
    final files = await _loadFiles();

    // Copy file to app documents directory
    final appDir = await getApplicationDocumentsDirectory();
    final projectFilesDir = Directory(
      '${appDir.path}/project_files/$projectKey',
    );
    if (!await projectFilesDir.exists()) {
      await projectFilesDir.create(recursive: true);
    }

    final fileId = _uuid.v4();
    final destPath = '${projectFilesDir.path}/$fileId-$fileName';
    await File(localPath).copy(destPath);

    final projectFile = ProjectFile(
      id: fileId,
      projectKey: projectKey,
      fileName: fileName,
      filePath: destPath,
      sizeBytes: sizeBytes,
      uploadedBy: uploadedBy,
      uploaderName: uploaderName,
      uploadedAt: DateTime.now(),
    );

    final projectFiles = files[projectKey] ?? [];
    projectFiles.add(projectFile);
    files[projectKey] = projectFiles;

    await _saveFiles(files);
    return projectFile;
  }

  @override
  Future<void> deleteFile(String id) async {
    final files = await _loadFiles();

    ProjectFile? fileToDelete;
    for (final projectKey in files.keys) {
      fileToDelete = files[projectKey]!.cast<ProjectFile?>().firstWhere(
        (f) => f?.id == id,
        orElse: () => null,
      );
      if (fileToDelete != null) {
        files[projectKey]!.removeWhere((f) => f.id == id);
        break;
      }
    }

    // Delete physical file
    if (fileToDelete != null) {
      final file = File(fileToDelete.filePath);
      if (await file.exists()) {
        await file.delete();
      }
    }

    await _saveFiles(files);
  }

  @override
  Future<String?> getFilePath(String id) async {
    final files = await _loadFiles();

    for (final projectFiles in files.values) {
      for (final file in projectFiles) {
        if (file.id == id) {
          return file.filePath;
        }
      }
    }

    return null;
  }

  void dispose() {
    _filesController.close();
  }
}
