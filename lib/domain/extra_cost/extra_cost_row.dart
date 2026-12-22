import 'package:equatable/equatable.dart';

class ExtraCostRow extends Equatable {
  final String id;
  final String projectKey;
  final String entryId;
  final String? buildingLabel;
  final Map<String, String> inputs;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Input field keys
  static const String wastageHrsPercent = 'wastageHrsPercent';
  static const String connectionAllowancePercent = 'connectionAllowancePercent';
  static const String extraHandlingAllowancePercent =
      'extraHandlingAllowancePercent';
  static const String parkingCost = 'parkingCost';
  static const String travellingCost = 'travellingCost';
  static const String boardingLodgingCost = 'boardingLodgingCost';
  static const String pmVisitsCost = 'pmVisitsCost';
  static const String overallProfitMarginPercent = 'overallProfitMarginPercent';
  static const String catalogItemId = 'catalogItemId';
  static const String category = 'category';
  static const String serial = 'serial';
  static const String itemName = 'itemName';
  static const String uom = 'uom';
  static const String quantity = 'quantity';
  static const String rate = 'rate';
  static const String markupMultiplier = 'markupMultiplier';

  const ExtraCostRow({
    required this.id,
    required this.projectKey,
    required this.entryId,
    this.buildingLabel,
    required this.inputs,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ExtraCostRow.create({
    String? id,
    required String projectKey,
    required String entryId,
    String? buildingLabel,
    Map<String, String>? inputs,
  }) {
    final now = DateTime.now();
    return ExtraCostRow(
      id: id ?? now.millisecondsSinceEpoch.toString(),
      projectKey: projectKey,
      entryId: entryId,
      buildingLabel: buildingLabel,
      inputs: inputs ?? {},
      createdAt: now,
      updatedAt: now,
    );
  }

  ExtraCostRow copyWith({
    String? id,
    String? projectKey,
    String? entryId,
    String? buildingLabel,
    Map<String, String>? inputs,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ExtraCostRow(
      id: id ?? this.id,
      projectKey: projectKey ?? this.projectKey,
      entryId: entryId ?? this.entryId,
      buildingLabel: buildingLabel ?? this.buildingLabel,
      inputs: inputs ?? this.inputs,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'projectKey': projectKey,
      'entryId': entryId,
      'buildingLabel': buildingLabel,
      'inputs': inputs,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ExtraCostRow.fromJson(Map<String, dynamic> json) {
    return ExtraCostRow(
      id: json['id'] as String,
      projectKey: json['projectKey'] as String,
      entryId: json['entryId'] as String,
      buildingLabel: json['buildingLabel'] as String?,
      inputs: Map<String, String>.from(json['inputs'] as Map),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  factory ExtraCostRow.fromMap(Map<String, dynamic> map) => ExtraCostRow(
    id: map['id'] as String? ?? '',
    projectKey: map['projectKey'] as String? ?? '',
    entryId: map['entryId'] as String? ?? '',
    buildingLabel: map['buildingLabel'] as String?,
    inputs: Map<String, String>.from(map['inputs'] as Map? ?? const {}),
    createdAt:
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
    updatedAt:
        DateTime.tryParse(map['updatedAt']?.toString() ?? '') ?? DateTime.now(),
  );

  @override
  List<Object?> get props => [
    id,
    projectKey,
    entryId,
    buildingLabel,
    inputs,
    createdAt,
    updatedAt,
  ];
}
