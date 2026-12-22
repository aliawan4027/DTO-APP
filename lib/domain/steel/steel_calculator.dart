import 'calculated_row.dart';
import 'steel_rates.dart';
import 'steel_row.dart';
import 'steel_section.dart';

/// Pure Dart calculator for steel tonnage
class SteelCalculator {
  /// Parse a numeric string, stripping $, ,, %, spaces
  static double _parseNumber(String? value) {
    if (value == null || value.isEmpty) return 0;
    final cleaned = value
        .replaceAll(RegExp(r'[\$,%\s]'), '')
        .replaceAll(',', '');
    return double.tryParse(cleaned) ?? 0;
  }

  /// Calculate one row: inputs + section + rates -> CalculatedRow
  /// projectRates: Optional project-specific multipliers (weldAllowance, massIncludingW, processing, totalHrs, indirect, fabricationComplexity, installationMargin)
  static CalculatedRow calculate({
    required Map<String, String> inputs,
    required SteelSection? section,
    required SteelRates rates,
    Map<String, double>? projectRates, // Optional project-specific rates
  }) {
    final needsHints = <String, String>{};

    // Parse inputs
    final qty = _parseNumber(inputs[SteelRow.qty]);
    final unitLength = _parseNumber(inputs[SteelRow.unitLength]);
    final unitWidth = _parseNumber(inputs[SteelRow.unitWidth]);

    // Treatment code (empty, "1", "2", "3", "g", "d")
    final treatment = inputs[SteelRow.treatment] ?? '';

    // Project-specific rates with defaults
    final weldAllowanceMultiplier = projectRates?['weldAllowance'] ?? 1.15;
    final massIncludingWMultiplier = projectRates?['massIncludingW'] ?? 1.15;
    final processingRate =
        projectRates?['processing'] ?? 350.0; // Default: Simple
    final totalHrsMultiplier = projectRates?['totalHrs'] ?? 20.0;
    final indirectCostRate = projectRates?['indirect'] ?? 450.0;
    final fabricationComplexity =
        projectRates?['fabricationComplexity'] ??
        100.0; // Default: Simple (100)
    final installationMargin =
        projectRates?['installationMargin'] ?? 0.0; // 0.0 for CC2, 0.15 for CC3
    final installationCostRate =
        projectRates?['installationCost'] ?? 0.0; // Installation Cost per tonne
    final matrixFabricationRate = projectRates?['fabricationRate'];
    final matrixHrsRate = projectRates?['hrsRate'];
    final matrixInstallationMargin = projectRates?['installationMarginRate'];
    final overallProfitMargin = projectRates?['overallProfitMarginRate'] ?? 0.0;

    // Check preconditions for section
    if (section == null) {
      needsHints['Mat Type'] = 'Section';
      needsHints['Kg/m'] = 'Section';
      needsHints['Area/m'] = 'Section';
      needsHints[r'MATERIAL COST $/ton'] = 'Section';
      return _buildCheckRow(needsHints);
    }

    // Mat Type from steel section
    final matType = section.matType;

    // Identify if plate
    final isPlate = section.isPlate;

    // Check preconditions for λ Length, S.AREA/W/CONN
    if (qty <= 0 || unitLength <= 0) {
      needsHints['λ Length'] = 'QTY, Unit Length';
      needsHints['S.AREA/W/CONN'] = 'QTY, Unit Length';
      if (!isPlate) {
        needsHints['Mass (T)'] = 'QTY, Unit Length';
        needsHints[r'MATERIAL COST Total'] = 'Section, QTY, Unit Length, h/mem';
        needsHints['BOLTs Cost'] = 'Section, QTY, Unit Length, h/mem';
        needsHints['PROCESSING Cost'] = 'Section, QTY, Unit Length, h/mem';
        needsHints['Total hrs'] = 'Section, QTY, Unit Length, h/mem';
        needsHints[r'FABRICATION COST $'] = 'Section, QTY, Unit Length, h/mem';
        needsHints[r'Cost $'] = 'Section, QTY, Unit Length, h/mem';
      }
    }

    // For plate, also need width
    if (isPlate && unitWidth <= 0) {
      needsHints['λ'] = 'QTY, Unit Length, Unit Width';
      needsHints['S.AREA/W/CONN'] = 'QTY, Unit Length, Unit Width';
    }

    // λ = QTY X UNIT LENGTH (for non-plate)
    // For plate: QTY X UNIT LENGTH X UNIT WIDTH
    final sLength = isPlate ? qty * unitLength * unitWidth : qty * unitLength;

    // If sLength is 0, many fields are CHECK
    if (sLength <= 0) {
      return _buildCheckRow(needsHints);
    }

    // KG/M from steel section
    final kgPerM = section.kgPerM;

    // AREA/M from steel section
    final areaPerM = section.areaPerM;

    // MASS(T) = KG/M X λ Length / 1000
    final mass = kgPerM * sLength / 1000;

    // SURFACE AREA = AREA/M X λ Length
    final surfaceArea = areaPerM * sLength;

    // Mass(T) Incl W = MASS(T) X weldAllowanceMultiplier (default 1.15)
    final massIncW = mass * weldAllowanceMultiplier;

    // Surface Area Incl W (using same multiplier)
    final surfaceAreaIncW = surfaceArea * massIncludingWMultiplier;

    // S.AREA/W/CONN = Surface Area Incl W (Surface Area × massIncludingW multiplier)
    final lm = surfaceAreaIncW;

    // HRS Rate from the matrix is the material rate when available.
    final materialCostPerTon = matrixHrsRate ?? section.ratePerTonne;
    final materialCost = materialCostPerTon * massIncW;

    // Rate $/t = ratePerTonne from steel section (admin value)
    final boltsCost = section.ratePerTonne;

    // PROCESSING COST = processingRate X MASS(T) (project-specific, default 350 for Simple complexity)
    final processingCost = processingRate * mass;

    // TOTAL HRS = MASS(T) X totalHrsMultiplier (project-specific, default 20)
    final totalHours = mass * totalHrsMultiplier;

    // Admin cost-matrix HRS and fabrication rates apply per tonne. Keep the
    // previous project complexity calculation when no matrix rate is supplied.
    final fabricationCost = matrixFabricationRate == null
        ? totalHours * fabricationComplexity
        : mass * matrixFabricationRate;

    // 1 COAT = 750 X MASS(T)
    final coat1Cost = treatment == '1'
        ? (projectRates?['zpRate'] ?? 750) * mass
        : 0;

    // 2 COAT = 1200 X MASS(T)
    final coat2Cost = treatment == '2'
        ? (projectRates?['hdgRate'] ?? 1200) * mass
        : 0;

    // 3 COAT = 3600 X MASS(T)
    final coat3Cost = treatment == '3'
        ? (projectRates?['threeCoatRate'] ?? 3600) * mass
        : 0;

    // GALV = IF UNIT LENGTH > 9.5 THEN MASS(T) X 2325 ELSE MASS(T) X 1550
    double galvCost = 0;
    if (treatment == 'g') {
      galvCost =
          mass * (projectRates?['hdgRate'] ?? (unitLength > 9.5 ? 2325 : 1550));
    } else if (treatment == 'd') {
      galvCost = mass * (projectRates?['hdgRate'] ?? 2325);
    } else if (treatment == 'f') {
      galvCost = mass * (projectRates?['fireRatingRate'] ?? 2325);
    }

    // INDIRECT COST = MASS(T) X indirectCostRate (project-specific, default 450)
    final indirectCost = mass * indirectCostRate;

    // DELIVERY LOAD = MASS(T) / 8 (rounded up to nearest whole number)
    final deliveryLoad = mass > 0 ? (mass / 8).ceilToDouble() : 0.0;

    // DELIVERY = (leave empty for now as per requirement)
    final deliveryCost = 0.0;

    // Surface treatment total (sum of all coatings)
    final surfaceTreatment = coat1Cost + coat2Cost + coat3Cost + galvCost;

    // Installation cost (sum of processing, bolts, and fabrication)
    final installationBase = processingCost + boltsCost + fabricationCost;

    // Project installation margin and the matrix margin are percentages of
    // the installation base, as represented in the cost matrix source sheet.
    final matrixInstallationMarginPercent =
        (matrixInstallationMargin ?? 0) / 100;
    final installationMultiplier = matrixInstallationMargin == null
        ? 1 + installationMargin
        : 1 + matrixInstallationMarginPercent;
    final installationCostTotal = installationBase * installationMultiplier;

    // Install/Cost = Mass(T) 1.15 × Installation Cost (per T)
    final installCost = massIncW * installationCostRate;

    // Apply overall profit margin to the complete pre-profit project cost.
    final costBeforeProfit =
        indirectCost +
        surfaceTreatment +
        installationCostTotal +
        installCost +
        materialCost;
    final costTotal = costBeforeProfit * (1 + overallProfitMargin / 100);

    // Check if all needed fields are ready
    final ready = qty > 0 && unitLength > 0 && (!isPlate || unitWidth > 0);

    if (!ready) {
      needsHints['Total hrs'] =
          'Section, QTY, Unit Length${isPlate ? ', Unit Width' : ''}, h/mem';
      needsHints[r'FABRICATION COST $'] =
          'Section, QTY, Unit Length${isPlate ? ', Unit Width' : ''}, h/mem';
      needsHints[r'Cost $'] =
          'Section, QTY, Unit Length${isPlate ? ', Unit Width' : ''}, h/mem';
    }

    return CalculatedRow(
      matType: matType,
      sLength: sLength,
      kgPerM: kgPerM,
      areaPerM: areaPerM,
      mass: mass,
      surfaceArea: surfaceArea,
      massIncW: massIncW,
      surfaceAreaIncW: surfaceAreaIncW,
      lm: lm,
      materialCostPerTon: materialCostPerTon,
      materialCostTotal: materialCost,
      boltsCost: boltsCost,
      processingCost: processingCost,
      totalHours: totalHours,
      fabricationCost: fabricationCost,
      coat1: coat1Cost,
      coat2: coat2Cost,
      coat3: coat3Cost,
      galv: galvCost,
      indirectCosts: indirectCost,
      deliveryLoad: deliveryLoad,
      delivery: deliveryCost,
      installCost: installCost,
      costTotal: costTotal,
      needsHints: needsHints,
    );
  }

  /// Build a row where most fields are CHECK
  static CalculatedRow _buildCheckRow(Map<String, String> hints) {
    return CalculatedRow(
      matType: checkValue,
      sLength: checkValue,
      kgPerM: checkValue,
      areaPerM: checkValue,
      mass: checkValue,
      surfaceArea: checkValue,
      massIncW: checkValue,
      surfaceAreaIncW: checkValue,
      lm: checkValue,
      materialCostPerTon: checkValue,
      materialCostTotal: checkValue,
      boltsCost: checkValue,
      processingCost: checkValue,
      totalHours: checkValue,
      fabricationCost: checkValue,
      coat1: checkValue,
      coat2: checkValue,
      coat3: checkValue,
      galv: checkValue,
      indirectCosts: checkValue,
      deliveryLoad: checkValue,
      delivery: checkValue,
      installCost: checkValue,
      costTotal: checkValue,
      needsHints: hints,
    );
  }
}
