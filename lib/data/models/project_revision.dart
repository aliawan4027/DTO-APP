import 'package:cloud_firestore/cloud_firestore.dart';

/// Project revision snapshot for cost changes
class ProjectRevision {
  final String id;
  final String projectKey; // FK to project
  final String revision; // A, B, C, etc.
  final String displayId; // baseId + revision, e.g., PW26999-B
  final bool isCurrent; // Which revision is accepted
  final DateTime savedAt;
  final String editedBy;
  final String editorName;

  // Cost snapshot
  final double localPrice;
  final double osPrice;
  final double hrs;
  final double crs;
  final double ratePerTon;
  final double zp;
  final double hdg;

  // Changed fields tracking
  final Map<String, dynamic> changes; // field -> {old, new, delta}
  /// Project fields and calculator collection rows captured for this revision.
  final Map<String, dynamic> snapshot;

  const ProjectRevision({
    required this.id,
    required this.projectKey,
    required this.revision,
    required this.displayId,
    required this.isCurrent,
    required this.savedAt,
    required this.editedBy,
    required this.editorName,
    required this.localPrice,
    required this.osPrice,
    required this.hrs,
    required this.crs,
    required this.ratePerTon,
    required this.zp,
    required this.hdg,
    required this.changes,
    this.snapshot = const {},
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'projectKey': projectKey,
    'revision': revision,
    'displayId': displayId,
    'isCurrent': isCurrent,
    'savedAt': savedAt.toIso8601String(),
    'editedBy': editedBy,
    'editorName': editorName,
    'localPrice': localPrice,
    'osPrice': osPrice,
    'hrs': hrs,
    'crs': crs,
    'ratePerTon': ratePerTon,
    'zp': zp,
    'hdg': hdg,
    'changes': changes,
    'snapshot': snapshot,
  };

  factory ProjectRevision.fromJson(Map<String, dynamic> json) =>
      ProjectRevision(
        id: json['id'] as String,
        projectKey: json['projectKey'] as String,
        revision: json['revision'] as String,
        displayId: json['displayId'] as String,
        isCurrent: json['isCurrent'] as bool? ?? false,
        savedAt: json['savedAt'] is Timestamp
            ? (json['savedAt'] as Timestamp).toDate()
            : json['savedAt'] is DateTime
            ? json['savedAt'] as DateTime
            : DateTime.parse(json['savedAt'].toString()),
        editedBy: json['editedBy'] as String,
        editorName: json['editorName'] as String,
        localPrice: (json['localPrice'] as num?)?.toDouble() ?? 0,
        osPrice: (json['osPrice'] as num?)?.toDouble() ?? 0,
        hrs: (json['hrs'] as num?)?.toDouble() ?? 0,
        crs: (json['crs'] as num?)?.toDouble() ?? 0,
        ratePerTon: (json['ratePerTon'] as num?)?.toDouble() ?? 0,
        zp: (json['zp'] as num?)?.toDouble() ?? 0,
        hdg: (json['hdg'] as num?)?.toDouble() ?? 0,
        changes: Map<String, dynamic>.from(json['changes'] as Map? ?? {}),
        snapshot: Map<String, dynamic>.from(json['snapshot'] as Map? ?? {}),
      );

  ProjectRevision copyWith({
    String? id,
    String? projectKey,
    String? revision,
    String? displayId,
    bool? isCurrent,
    DateTime? savedAt,
    String? editedBy,
    String? editorName,
    double? localPrice,
    double? osPrice,
    double? hrs,
    double? crs,
    double? ratePerTon,
    double? zp,
    double? hdg,
    Map<String, dynamic>? changes,
    Map<String, dynamic>? snapshot,
  }) => ProjectRevision(
    id: id ?? this.id,
    projectKey: projectKey ?? this.projectKey,
    revision: revision ?? this.revision,
    displayId: displayId ?? this.displayId,
    isCurrent: isCurrent ?? this.isCurrent,
    savedAt: savedAt ?? this.savedAt,
    editedBy: editedBy ?? this.editedBy,
    editorName: editorName ?? this.editorName,
    localPrice: localPrice ?? this.localPrice,
    osPrice: osPrice ?? this.osPrice,
    hrs: hrs ?? this.hrs,
    crs: crs ?? this.crs,
    ratePerTon: ratePerTon ?? this.ratePerTon,
    zp: zp ?? this.zp,
    hdg: hdg ?? this.hdg,
    changes: changes ?? this.changes,
    snapshot: snapshot ?? this.snapshot,
  );
}
