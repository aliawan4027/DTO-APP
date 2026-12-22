import 'steel_rates.dart';
import 'steel_row.dart';
import 'steel_section.dart';
import 'steel_calculator.dart';

/// Summary of all rows - used in Live Summary
class SteelSummary {
  final double mass; // Total mass T
  final double zpMass; // Treatment "1"
  final double hdgMass; // Treatment "g"
  final double ps3Mass; // Treatment "3"
  final int loads; // Number of loads
  final double delivery; // Total delivery cost
  final double transport; // Painter transport
  final double installation; // Installation cost
  final double installationMargin; // Margin on installation
  final double installationTotal; // Installation + margin
  final double material; // Total material cost
  final double bolts; // Total bolts cost
  final double fabrication; // Total fabrication cost
  final double processing; // Total processing cost
  final double indirect; // Total indirect cost
  final double rolling; // Total rolling/camber
  final double welding; // LM Welds * weldRate
  final double coating; // coat1 + coat2 + coat3 + galv
  final double coat1; // Total coat1
  final double coat2; // Total coat2
  final double coat3; // Total coat3
  final double galv; // Total galv
  final double waste; // Calculated waste
  final double handling; // Handling cost
  final double weldingTest; // Welding test
  final double touchup; // Touch-up cost
  final double cranage; // Cranage cost
  final double storage; // Storage cost
  final double
  step1; // material+bolts+fabrication+processing+welding+coating+delivery+transport
  final double
  associated; // waste+handling+rolling+weldingTest+touchup+cranage+storage
  final double steelSubtotal; // step1 + associated
  final double steelMargin; // Margin on steel
  final double steelTotal; // steelSubtotal + margin
  final bool hasSteel; // Any rows?
  final double
  localTotal; // indirect + (hasSteel ? steelTotal : 0) + installationTotal
  final double offshoreTotal; // offshore fabrication path
  final double ratePerTon; // localTotal / mass or 0

  const SteelSummary({
    required this.mass,
    required this.zpMass,
    required this.hdgMass,
    required this.ps3Mass,
    required this.loads,
    required this.delivery,
    required this.transport,
    required this.installation,
    required this.installationMargin,
    required this.installationTotal,
    required this.material,
    required this.bolts,
    required this.fabrication,
    required this.processing,
    required this.indirect,
    required this.rolling,
    required this.welding,
    required this.coating,
    required this.coat1,
    required this.coat2,
    required this.coat3,
    required this.galv,
    required this.waste,
    required this.handling,
    required this.weldingTest,
    required this.touchup,
    required this.cranage,
    required this.storage,
    required this.step1,
    required this.associated,
    required this.steelSubtotal,
    required this.steelMargin,
    required this.steelTotal,
    required this.hasSteel,
    required this.localTotal,
    required this.offshoreTotal,
    required this.ratePerTon,
  });

  /// Empty summary (all zeros)
  factory SteelSummary.empty() => const SteelSummary(
    mass: 0,
    zpMass: 0,
    hdgMass: 0,
    ps3Mass: 0,
    loads: 0,
    delivery: 0,
    transport: 0,
    installation: 0,
    installationMargin: 0,
    installationTotal: 0,
    material: 0,
    bolts: 0,
    fabrication: 0,
    processing: 0,
    indirect: 0,
    rolling: 0,
    welding: 0,
    coating: 0,
    coat1: 0,
    coat2: 0,
    coat3: 0,
    galv: 0,
    waste: 0,
    handling: 0,
    weldingTest: 0,
    touchup: 0,
    cranage: 0,
    storage: 0,
    step1: 0,
    associated: 0,
    steelSubtotal: 0,
    steelMargin: 0,
    steelTotal: 0,
    hasSteel: false,
    localTotal: 0,
    offshoreTotal: 0,
    ratePerTon: 0,
  );
}

/// Calculator for the summary of all rows
class SteelSummaryCalculator {
  /// Summarise all rows using their calculated snapshots and the rates
  static SteelSummary summarise({
    required List<SteelRow> rows,
    required SteelRates rates,
    required List<SteelSection> sections,
    double otherModuleTotals = 0,
  }) {
    // Return empty summary if no rows
    if (rows.isEmpty) {
      return SteelSummary.empty();
    }

    // Parse treatment from raw inputs or calculated snapshots
    double totalMass = 0;
    double zpMass = 0;
    double hdgMass = 0;
    double ps3Mass = 0;
    double totalMaterial = 0;
    double totalBolts = 0;
    double totalProcessing = 0;
    double totalFabrication = 0;
    double totalIndirect = 0;
    double totalRolling = 0;
    double totalCoat1 = 0;
    double totalCoat2 = 0;
    double totalCoat3 = 0;
    double totalGalv = 0;
    double totalLmWelds = 0;

    for (final row in rows) {
      // If no calculated snapshot, calculate on-the-fly
      Map<String, dynamic> snapshot = row.calculatedSnapshot;
      if (snapshot.isEmpty) {
        // Calculate on the fly
        final sectionName = row.inputs[SteelRow.steelSection] ?? '';
        final section = sections.cast<SteelSection?>().firstWhere(
          (s) => s?.designation == sectionName,
          orElse: () => null,
        );
        final calculated = SteelCalculator.calculate(
          inputs: row.inputs,
          section: section,
          rates: rates,
        );
        snapshot = calculated.toMap();
      }

      // Extract from calculated snapshot
      final massValue = snapshot['Mass (T) Incl W'];
      final mass = _toDouble(massValue);
      totalMass += mass;

      // Treatment (from inputs)
      final treatment = row.inputs['Type of Surface Treatment'] ?? '';
      if (treatment == '1') {
        zpMass += mass;
      } else if (treatment == 'g') {
        hdgMass += mass;
      } else if (treatment == '3') {
        ps3Mass += mass;
      }

      // Material cost
      totalMaterial += _toDouble(snapshot['MATERIAL COST Total']);

      // Bolts
      totalBolts += _toDouble(snapshot['BOLTs Cost']);

      // Processing
      totalProcessing += _toDouble(snapshot['PROCESSING Cost']);

      // Fabrication
      totalFabrication += _toDouble(snapshot[r'FABRICATION COST $']);

      // Indirect
      totalIndirect += _toDouble(snapshot['In-Direct Costs']);

      // Rolling/Camber
      totalRolling += _parseNumber(row.inputs['Rolling/Camber'] ?? '');

      // Coatings
      totalCoat1 += _toDouble(snapshot['1 COAT']);
      totalCoat2 += _toDouble(snapshot['2 COAT']);
      totalCoat3 += _toDouble(snapshot['3 COAT']);
      totalGalv += _toDouble(snapshot['GALV']);

      // LM Welds
      totalLmWelds += _parseNumber(row.inputs['LM Welds'] ?? '');
    }

    // Delivery
    final loads = totalMass > 0 ? (totalMass / rates.loadSize).ceil() : 0;
    final deliveryCost = loads.toDouble() * rates.delivery;
    final transportCost = loads.toDouble() * rates.painterTransport;

    // Coating total
    final coating = totalCoat1 + totalCoat2 + totalCoat3 + totalGalv;

    // Installation
    final installationCost = totalMass * rates.installation;
    final installationMargin = installationCost * rates.profit / 100;
    final installationTotal = installationCost + installationMargin;

    // Welding cost
    final weldingCost = totalLmWelds * rates.weldRate;

    // Waste (only BHP, PL, RHS&Pipe, WB - estimate from materials)
    // For now, sum of all materials * waste%
    final wasteCost = totalMaterial * rates.waste / 100;

    // Handling
    double handlingCost = 0;
    if (rates.handlingPerTonne && totalMass > 0) {
      handlingCost = totalMass * rates.handling;
    } else if (!rates.handlingPerTonne && rows.isNotEmpty) {
      handlingCost = rates.handling;
    }

    // Welding test
    final weldingTestCost = rates.weldingTest * rates.weldingVisits;

    // Touch-up
    final touchupCost = coating * rates.touchup / 100;

    // Step 1 & associated
    final step1 =
        totalMaterial +
        totalBolts +
        totalFabrication +
        totalProcessing +
        weldingCost +
        coating +
        deliveryCost +
        transportCost;
    final associated =
        wasteCost +
        handlingCost +
        totalRolling +
        weldingTestCost +
        touchupCost +
        rates.cranage +
        rates.storage;
    final steelSubtotal = step1 + associated;
    final steelMargin = steelSubtotal * rates.profit / 100;
    final steelTotal = steelSubtotal + steelMargin;

    final hasSteel = rows.isNotEmpty;
    final localTotal =
        totalIndirect +
        (hasSteel ? steelTotal : 0) +
        installationTotal +
        otherModuleTotals;

    // Offshore path
    double offshoreTotal = 0;
    if (rates.offshoreFabrication > 0) {
      offshoreTotal =
          totalIndirect +
          totalMass * rates.offshoreFabrication +
          installationTotal +
          otherModuleTotals;
    }

    final ratePerTon = totalMass > 0 ? localTotal / totalMass : 0.0;

    return SteelSummary(
      mass: totalMass,
      zpMass: zpMass,
      hdgMass: hdgMass,
      ps3Mass: ps3Mass,
      loads: loads,
      delivery: deliveryCost,
      transport: transportCost,
      installation: installationCost,
      installationMargin: installationMargin,
      installationTotal: installationTotal,
      material: totalMaterial,
      bolts: totalBolts,
      fabrication: totalFabrication,
      processing: totalProcessing,
      indirect: totalIndirect,
      rolling: totalRolling,
      welding: weldingCost,
      coating: coating,
      coat1: totalCoat1,
      coat2: totalCoat2,
      coat3: totalCoat3,
      galv: totalGalv,
      waste: wasteCost,
      handling: handlingCost,
      weldingTest: weldingTestCost,
      touchup: touchupCost,
      cranage: rates.cranage,
      storage: rates.storage,
      step1: step1,
      associated: associated,
      steelSubtotal: steelSubtotal,
      steelMargin: steelMargin,
      steelTotal: steelTotal,
      hasSteel: hasSteel,
      localTotal: localTotal,
      offshoreTotal: offshoreTotal,
      ratePerTon: ratePerTon,
    );
  }

  /// Parse a numeric string
  static double _parseNumber(String value) {
    if (value.isEmpty) return 0;
    final cleaned = value
        .replaceAll(RegExp(r'[\$,%\s]'), '')
        .replaceAll(',', '');
    return double.tryParse(cleaned) ?? 0;
  }

  /// Convert dynamic value to double
  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    return 0;
  }
}
