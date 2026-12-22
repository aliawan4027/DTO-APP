import 'package:equatable/equatable.dart';

class AdditionalItemRow extends Equatable {
  final String id;
  final String projectKey;
  final String entryId;
  final String? buildingLabel;
  final Map<String, String> inputs;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Input field keys
  static const String groutingCost = 'groutingCost';
  static const String hdBoltsCost = 'hdBoltsCost';
  static const String chemsetCost = 'chemsetCost';
  static const String location = 'location';
  static const String partNo = 'partNo';
  static const String section = 'section';
  static const String qty = 'qty';
  static const String rate = 'rate';

  const AdditionalItemRow({
    required this.id,
    required this.projectKey,
    required this.entryId,
    this.buildingLabel,
    required this.inputs,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AdditionalItemRow.create({
    required String projectKey,
    required String entryId,
    String? buildingLabel,
    Map<String, String>? inputs,
  }) {
    final now = DateTime.now();
    return AdditionalItemRow(
      id: now.millisecondsSinceEpoch.toString(),
      projectKey: projectKey,
      entryId: entryId,
      buildingLabel: buildingLabel,
      inputs: inputs ?? {},
      createdAt: now,
      updatedAt: now,
    );
  }

  AdditionalItemRow copyWith({
    String? id,
    String? projectKey,
    String? entryId,
    String? buildingLabel,
    Map<String, String>? inputs,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AdditionalItemRow(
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

  factory AdditionalItemRow.fromJson(Map<String, dynamic> json) {
    return AdditionalItemRow(
      id: json['id'] as String,
      projectKey: json['projectKey'] as String,
      entryId: json['entryId'] as String,
      buildingLabel: json['buildingLabel'] as String?,
      inputs: Map<String, String>.from(json['inputs'] as Map),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  /// Alias for fromJson for compatibility
  factory AdditionalItemRow.fromMap(Map<String, dynamic> map) =>
      AdditionalItemRow.fromJson(map);

  /// Alias for toJson for compatibility
  Map<String, dynamic> toMap() => toJson();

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
