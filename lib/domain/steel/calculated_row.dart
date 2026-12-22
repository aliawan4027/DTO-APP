/// Result of calculating one steel row.
class CalculatedRow {
  final String matType; // "BHP", "PL", "RHS&Pipe", "WB" or CHECK
  final dynamic sLength; // m or CHECK
  final dynamic kgPerM; // kg/m or CHECK
  final dynamic areaPerM; // m²/m or CHECK
  final dynamic mass; // T (3 decimals) or CHECK
  final dynamic surfaceArea; // m² or CHECK
  final dynamic massIncW; // T (3 decimals) or CHECK
  final dynamic surfaceAreaIncW; // m² or CHECK
  final dynamic
  lm; // S.AREA/W/CONN = Surface Area × massIncludingW multiplier (1.15) or CHECK
  final dynamic materialCostPerTon; // $/T or CHECK
  final dynamic materialCostTotal; // $ or CHECK
  final dynamic boltsCost; // Bolt cost from the configured per-tonne rate
  final dynamic processingCost; // $ or CHECK
  final dynamic totalHours; // Man Hours or CHECK
  final dynamic fabricationCost; // Feb/Cost or CHECK
  final dynamic rollingCost; // Manual rolling / precambering amount or CHECK
  final dynamic coat1; // $ or CHECK
  final dynamic coat2; // $ or CHECK
  final dynamic coat3; // $ or CHECK
  final dynamic galv; // $ or CHECK
  final dynamic indirectCosts; // $ or CHECK
  final dynamic deliveryLoad; // loads or CHECK
  final dynamic delivery; // $ or CHECK
  final dynamic
  installCost; // $ or CHECK (Mass(T) 1.15 × Installation Cost per Tonne)
  final dynamic costTotal; // $ or CHECK

  /// Which fields need what: populated during calculation
  final Map<String, String> needsHints; // { fieldName: "hint text" }

  const CalculatedRow({
    required this.matType,
    required this.sLength,
    required this.kgPerM,
    required this.areaPerM,
    required this.mass,
    required this.surfaceArea,
    required this.massIncW,
    required this.surfaceAreaIncW,
    required this.lm,
    required this.materialCostPerTon,
    required this.materialCostTotal,
    required this.boltsCost,
    required this.processingCost,
    required this.totalHours,
    required this.fabricationCost,
    required this.rollingCost,
    required this.coat1,
    required this.coat2,
    required this.coat3,
    required this.galv,
    required this.indirectCosts,
    required this.deliveryLoad,
    required this.delivery,
    required this.installCost,
    required this.costTotal,
    this.needsHints = const {},
  });

  /// Convert to ordered list matching the UI order
  List<dynamic> toOrderedList() => [
    matType,
    sLength,
    kgPerM,
    areaPerM,
    mass,
    surfaceArea,
    massIncW,
    surfaceAreaIncW,
    lm,
    materialCostPerTon,
    materialCostTotal,
    boltsCost,
    processingCost,
    totalHours,
    fabricationCost,
    rollingCost,
    coat1,
    coat2,
    coat3,
    galv,
    indirectCosts,
    deliveryLoad,
    delivery,
    installCost,
    costTotal,
  ];

  /// Convert to map for display/export
  Map<String, dynamic> toMap() {
    final fields = [
      'Mat Type',
      'λ Length',
      'Kg/m',
      'Area/m',
      'Mass (T)',
      'Surface Area',
      'Mass (T) Incl W',
      'S. Area (Inc. W)',
      'S.AREA/W/CONN',
      r'MATERIAL COST $/ton',
      'MATERIAL COST Total',
      'Bolt Cost',
      'PROCESSING Cost',
      'Man Hours',
      'Feb/Cost',
      'Rolling/Precambering Cost',
      '1 COAT',
      '2 COAT',
      '3 COAT',
      'GALV',
      'In-Direct Costs',
      'Delivery Load',
      'Delivery',
      'Install/Cost',
      r'Cost $',
    ];
    final values = toOrderedList();
    return {for (int i = 0; i < fields.length; i++) fields[i]: values[i]};
  }

  /// Is a field available (not CHECK)?
  bool isAvailable(String fieldName) =>
      !_getValue(fieldName).toString().contains('CHECK');

  /// Get value by field name
  dynamic _getValue(String fieldName) {
    switch (fieldName) {
      case 'Mat Type':
        return matType;
      case 'λ Length':
        return sLength;
      case 'Kg/m':
        return kgPerM;
      case 'Area/m':
        return areaPerM;
      case 'Mass (T)':
        return mass;
      case 'Surface Area':
        return surfaceArea;
      case 'Mass (T) Incl W':
        return massIncW;
      case 'S. Area (Inc. W)':
        return surfaceAreaIncW;
      case 'S.AREA/W/CONN':
        return lm;
      case r'MATERIAL COST $/ton':
        return materialCostPerTon;
      case 'MATERIAL COST Total':
        return materialCostTotal;
      case 'Bolt Cost':
        return boltsCost;
      case 'PROCESSING Cost':
        return processingCost;
      case 'Man Hours':
        return totalHours;
      case 'Feb/Cost':
        return fabricationCost;
      case 'Rolling/Precambering Cost':
        return rollingCost;
      case '1 COAT':
        return coat1;
      case '2 COAT':
        return coat2;
      case '3 COAT':
        return coat3;
      case 'GALV':
        return galv;
      case 'In-Direct Costs':
        return indirectCosts;
      case 'Delivery Load':
        return deliveryLoad;
      case 'Delivery':
        return delivery;
      case 'Install/Cost':
        return installCost;
      case r'Cost $':
        return costTotal;
      default:
        return 'CHECK';
    }
  }
}

/// Sentinel value for CHECK state
const String checkValue = 'CHECK';

/// Is this value a check state?
bool isCheck(dynamic value) => value.toString() == checkValue;
