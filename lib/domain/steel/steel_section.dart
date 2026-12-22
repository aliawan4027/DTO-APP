/// Steel section master data - immutable model
class SteelSection {
  static const double markUpPercent = 8.0;

  final String designation;
  final double kgPerM;
  final double areaPerM;
  final String matType; // "BHP", "PL", "RHS&Pipe", "WB"
  final double ratePerTonne;

  /// Dollar markup shown on the Steel Rate Card for this section.
  double get markUpDollarPerTonne => ratePerTonne * markUpPercent / 100;

  /// Base rate plus the dollar markup shown on the Steel Rate Card.
  double get materialRatePerTonne => ratePerTonne + markUpDollarPerTonne;

  const SteelSection({
    required this.designation,
    required this.kgPerM,
    required this.areaPerM,
    required this.matType,
    required this.ratePerTonne,
  });

  /// Steel section is a plate if matType is "PL"
  bool get isPlate => matType == 'PL';

  Map<String, dynamic> toMap() => {
    'designation': designation,
    'kgPerM': kgPerM,
    'areaPerM': areaPerM,
    'matType': matType,
    'ratePerTonne': ratePerTonne,
  };

  factory SteelSection.fromMap(Map<String, dynamic> map) => SteelSection(
    designation: map['designation'] as String,
    kgPerM: (map['kgPerM'] as num).toDouble(),
    areaPerM: (map['areaPerM'] as num).toDouble(),
    matType: map['matType'] as String,
    ratePerTonne: (map['ratePerTonne'] as num).toDouble(),
  );

  SteelSection copyWith({
    String? designation,
    double? kgPerM,
    double? areaPerM,
    String? matType,
    double? ratePerTonne,
  }) => SteelSection(
    designation: designation ?? this.designation,
    kgPerM: kgPerM ?? this.kgPerM,
    areaPerM: areaPerM ?? this.areaPerM,
    matType: matType ?? this.matType,
    ratePerTonne: ratePerTonne ?? this.ratePerTonne,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SteelSection &&
          runtimeType == other.runtimeType &&
          designation == other.designation;

  @override
  int get hashCode => designation.hashCode;

  @override
  String toString() =>
      'SteelSection(designation: $designation, kgPerM: $kgPerM, areaPerM: $areaPerM)';
}
