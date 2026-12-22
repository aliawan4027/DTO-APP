/// File attachment for Project Details
class ProjectFile {
  final String id;
  final String projectKey; // FK to project
  final String fileName;
  final String filePath; // Local path
  final int sizeBytes;
  final String uploadedBy;
  final String uploaderName;
  final DateTime uploadedAt;

  const ProjectFile({
    required this.id,
    required this.projectKey,
    required this.fileName,
    required this.filePath,
    required this.sizeBytes,
    required this.uploadedBy,
    required this.uploaderName,
    required this.uploadedAt,
  });

  String get sizeFormatted {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024)
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'projectKey': projectKey,
    'fileName': fileName,
    'filePath': filePath,
    'sizeBytes': sizeBytes,
    'uploadedBy': uploadedBy,
    'uploaderName': uploaderName,
    'uploadedAt': uploadedAt.toIso8601String(),
  };

  factory ProjectFile.fromJson(Map<String, dynamic> json) => ProjectFile(
    id: json['id'] as String,
    projectKey: json['projectKey'] as String,
    fileName: json['fileName'] as String,
    filePath: json['filePath'] as String,
    sizeBytes: json['sizeBytes'] as int,
    uploadedBy: json['uploadedBy'] as String,
    uploaderName: json['uploaderName'] as String,
    uploadedAt: DateTime.parse(json['uploadedAt'] as String),
  );
}
