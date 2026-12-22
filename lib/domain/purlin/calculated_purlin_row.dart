/// Result of purlin calculation
class CalculatedPurlinRow {
  // Inputs echoed back
  final String section;
  final double? spacing;
  final double? span;
  final double? length;
  final int? qtyManual;

  // Calculated values
  final dynamic qty; // int or 'AUTO' or 'CHECK'
  final bool qtyIsAuto;
  final double? kgPerM;
  final double? totalLM;
  final double? wastageLM;
  final double? dollarPerM;
  final double? weightKg;
  final double? supplyCost;
  final double? installRate;
  final double? installationCost;
  final double? totalCost;

  // Helper messages
  final Map<String, String> needsHints;

  const CalculatedPurlinRow({
    required this.section,
    this.spacing,
    this.span,
    this.length,
    this.qtyManual,
    required this.qty,
    required this.qtyIsAuto,
    this.kgPerM,
    this.totalLM,
    this.wastageLM,
    this.dollarPerM,
    this.weightKg,
    this.supplyCost,
    this.installRate,
    this.installationCost,
    this.totalCost,
    required this.needsHints,
  });

  Map<String, dynamic> toMap() => {
    'section': section,
    'spacing': spacing,
    'span': span,
    'length': length,
    'qtyManual': qtyManual,
    'qty': qty is int ? qty : qty.toString(),
    'qtyIsAuto': qtyIsAuto,
    'kgPerM': kgPerM,
    'totalLM': totalLM,
    'wastageLM': wastageLM,
    'dollarPerM': dollarPerM,
    'weightKg': weightKg,
    'supplyCost': supplyCost,
    'installRate': installRate,
    'installationCost': installationCost,
    'totalCost': totalCost,
    'needsHints': needsHints,
  };
}

/// Sentinel value for fields that cannot be computed yet
const checkValue = 'CHECK';
