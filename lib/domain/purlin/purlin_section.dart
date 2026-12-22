/// Purlin section master data - immutable model
class PurlinSection {
  final String designation; // e.g. "20019C", "25019Z"
  final double kgPerM;
  final double supplyRatePerM; // $/M

  const PurlinSection({
    required this.designation,
    required this.kgPerM,
    required this.supplyRatePerM,
  });

  Map<String, dynamic> toMap() => {
    'designation': designation,
    'kgPerM': kgPerM,
    'supplyRatePerM': supplyRatePerM,
  };

  factory PurlinSection.fromMap(Map<String, dynamic> map) => PurlinSection(
    designation: map['designation'] as String,
    kgPerM: (map['kgPerM'] as num).toDouble(),
    supplyRatePerM: (map['supplyRatePerM'] as num).toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PurlinSection &&
          runtimeType == other.runtimeType &&
          designation == other.designation;

  @override
  int get hashCode => designation.hashCode;
}
