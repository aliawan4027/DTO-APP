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
  /// projectRates: optional project overrides for allowances and rates.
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

    // Project overrides take precedence; otherwise use the configured rates.
    final massIncludingWMultiplier =
        projectRates?['massIncludingW'] ?? rates.weldAllowance;
    final processingRate = projectRates?['processing'] ?? rates.processing;
    final totalHrsMultiplier =
        projectRates?['totalHrs'] ?? rates.fabricationHours;
    final indirectCostRate = projectRates?['indirect'] ?? rates.indirect;
    final labourRatePerHour =
        projectRates?['fabricationComplexity'] ?? rates.fabricationRate;
    final installationCostRate =
        projectRates?['installationCost'] ?? 0.0; // Installation Cost per tonne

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
        needsHints['Bolt Cost'] = 'Section, QTY, Unit Length';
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

    // For plates, λ Length stores total area and kgPerM is the section's kg/m².
    final mass = kgPerM * sLength / 1000;

    // Plate area-per-tonne is multiplied by net weight. Other sections use
    // their surface area per metre from the selected Steel Rate Card row.
    final surfaceArea = isPlate ? mass * areaPerM : areaPerM * sLength;

    final massIncW = mass * massIncludingWMultiplier;

    // Surface Area Incl W (using same multiplier)
    final surfaceAreaIncW = surfaceArea * massIncludingWMultiplier;

    // S.AREA/W/CONN = Surface Area Incl W (Surface Area × massIncludingW multiplier)
    final lm = surfaceAreaIncW;

    // Material rate comes from the selected Steel Rate Card section row.
    final materialCostPerTon = section.ratePerTonne;
    final materialCost = materialCostPerTon * massIncW;

    final boltsCost = rates.bolts * massIncW;

    final processingCost = processingRate * massIncW;

    final totalHours = massIncW * totalHrsMultiplier;

    final fabricationCost = totalHours * labourRatePerHour;

    final coat1Cost = treatment == '1'
        ? (projectRates?['zpRate'] ?? rates.coat1) * massIncW
        : 0;

    final coat2Cost = treatment == '2'
        ? (projectRates?['twoCoatRate'] ?? rates.coat2) * massIncW
        : 0;

    final coat3Cost = treatment == '3'
        ? (projectRates?['threeCoatRate'] ?? rates.coat3) * massIncW
        : 0;

    double galvCost = 0;
    if (treatment == 'g' || treatment == 'd') {
      final galvanizingRate = unitLength >= 9.5
          ? rates.galvLong
          : rates.galvShort;
      galvCost = massIncW * galvanizingRate;
    } else if (treatment == 'f') {
      galvCost = massIncW * (projectRates?['fireRatingRate'] ?? 0);
    }

    final indirectCost = massIncW * indirectCostRate;

    // Rows contribute fractional loads; round only after summing the project.
    final deliveryLoad = rates.loadSize > 0 ? massIncW / rates.loadSize : 0.0;

    // DELIVERY = (leave empty for now as per requirement)
    final deliveryCost = 0.0;
    final rollingCost = _parseNumber(inputs[SteelRow.rollingCamber]);

    // Surface treatment total (sum of all coatings)
    final surfaceTreatment = coat1Cost + coat2Cost + coat3Cost + galvCost;

    // Keep the separate installation display field based on weighted mass.
    final installCost = massIncW * installationCostRate;

    final costTotal =
        materialCost +
        boltsCost +
        processingCost +
        fabricationCost +
        surfaceTreatment +
        rollingCost +
        indirectCost;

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
      rollingCost: rollingCost,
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
      rollingCost: checkValue,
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
