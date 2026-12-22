/// Purlin row - stores user inputs and calculated values
class PurlinRow {
  final String id;
  final String projectKey;
  final String entryId; // Groups rows into saved entries

  // User inputs
  final Map<String, String>
  inputs; // ser, drg, rev, location, partNo, section, spacing, span, length, qtyManual

  // Calculated snapshot (cached for performance)
  final Map<String, dynamic> calculatedSnapshot;

  // Metadata
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;
  final String updatedBy;
  final String? buildingLabel;

  // Input field keys
  static const String ser = 'ser';
  static const String drg = 'drg';
  static const String rev = 'rev';
  static const String location = 'location';
  static const String partNo = 'partNo';
  static const String section = 'section';
  static const String spacing = 'spacing';
  static const String span = 'span';
  static const String length = 'length';
  static const String qtyManual = 'qtyManual';

  const PurlinRow({
    required this.id,
    required this.projectKey,
    required this.entryId,
    required this.inputs,
    required this.calculatedSnapshot,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
    required this.updatedBy,
    this.buildingLabel,
  });

  factory PurlinRow.empty({
    required String projectKey,
    String? buildingLabel,
  }) => PurlinRow(
    id: 'row_${DateTime.now().millisecondsSinceEpoch}',
    projectKey: projectKey,
    entryId: 'unsaved',
    inputs: const {},
    calculatedSnapshot: const {},
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
    createdBy: 'current',
    updatedBy: 'current',
    buildingLabel: buildingLabel,
  );

  PurlinRow copyWith({
    String? id,
    String? projectKey,
    String? entryId,
    Map<String, String>? inputs,
    Map<String, dynamic>? calculatedSnapshot,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? updatedBy,
    String? buildingLabel,
  }) => PurlinRow(
    id: id ?? this.id,
    projectKey: projectKey ?? this.projectKey,
    entryId: entryId ?? this.entryId,
    inputs: inputs ?? this.inputs,
    calculatedSnapshot: calculatedSnapshot ?? this.calculatedSnapshot,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    createdBy: createdBy ?? this.createdBy,
    updatedBy: updatedBy ?? this.updatedBy,
    buildingLabel: buildingLabel ?? this.buildingLabel,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'projectKey': projectKey,
    'entryId': entryId,
    'inputs': inputs,
    'calculatedSnapshot': calculatedSnapshot,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'createdBy': createdBy,
    'updatedBy': updatedBy,
    'buildingLabel': buildingLabel,
  };

  factory PurlinRow.fromMap(Map<String, dynamic> map) => PurlinRow(
    id: map['id'] as String,
    projectKey: map['projectKey'] as String,
    entryId: map['entryId'] as String,
    inputs: Map<String, String>.from(map['inputs'] as Map),
    calculatedSnapshot: Map<String, dynamic>.from(
      map['calculatedSnapshot'] as Map? ?? {},
    ),
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
    createdBy: map['createdBy'] as String,
    updatedBy: map['updatedBy'] as String,
    buildingLabel: map['buildingLabel'] as String?,
  );
}
