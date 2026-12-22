import 'package:cloud_firestore/cloud_firestore.dart';

/// Purlin section model for management
class PurlinSection {
  final String id;
  final String section;
  final String descript;
  final double kgm;
  final double m2m;
  final double lmRate;
  final String base;
  final String sortBase;
  final double lmPerT;
  final double metrollRatePerT;
  final double costPerLm;
  final DateTime createdAt;
  final DateTime updatedAt;

  PurlinSection({
    required this.id,
    required this.section,
    required this.descript,
    required this.kgm,
    required this.m2m,
    required this.lmRate,
    required this.base,
    required this.sortBase,
    required this.lmPerT,
    required this.metrollRatePerT,
    required this.costPerLm,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PurlinSection.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PurlinSection(
      id: doc.id,
      section: data['section'] ?? '',
      descript: data['descript'] ?? '',
      kgm: (data['kgm'] ?? 0).toDouble(),
      m2m: (data['m2m'] ?? 0).toDouble(),
      lmRate: (data['lmRate'] ?? 0).toDouble(),
      base: data['base'] ?? '',
      sortBase: data['sortBase'] ?? '',
      lmPerT: (data['lmPerT'] ?? 0).toDouble(),
      metrollRatePerT: (data['metrollRatePerT'] ?? 0).toDouble(),
      costPerLm: (data['costPerLm'] ?? 0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'section': section,
      'descript': descript,
      'kgm': kgm,
      'm2m': m2m,
      'lmRate': lmRate,
      'base': base,
      'sortBase': sortBase,
      'lmPerT': lmPerT,
      'metrollRatePerT': metrollRatePerT,
      'costPerLm': costPerLm,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  PurlinSection copyWith({
    String? id,
    String? section,
    String? descript,
    double? kgm,
    double? m2m,
    double? lmRate,
    String? base,
    String? sortBase,
    double? lmPerT,
    double? metrollRatePerT,
    double? costPerLm,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PurlinSection(
      id: id ?? this.id,
      section: section ?? this.section,
      descript: descript ?? this.descript,
      kgm: kgm ?? this.kgm,
      m2m: m2m ?? this.m2m,
      lmRate: lmRate ?? this.lmRate,
      base: base ?? this.base,
      sortBase: sortBase ?? this.sortBase,
      lmPerT: lmPerT ?? this.lmPerT,
      metrollRatePerT: metrollRatePerT ?? this.metrollRatePerT,
      costPerLm: costPerLm ?? this.costPerLm,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
