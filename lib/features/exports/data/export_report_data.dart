import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/additional_item_providers.dart';
import '../../../core/providers/cost_matrix_provider.dart';
import '../../../core/providers/extra_cost_providers.dart';
import '../../../core/providers/project_provider.dart';
import '../../../core/providers/purlin_providers.dart';
import '../../../core/providers/steel_providers.dart';
import '../../../data/models/project.dart';
import '../../../domain/additional_item/additional_item_calculator.dart';
import '../../../domain/additional_item/additional_item_row.dart';
import '../../../domain/extra_cost/extra_cost_calculator.dart';
import '../../../domain/extra_cost/extra_cost_row.dart';
import '../../../domain/purlin/purlin_calculator.dart';
import '../../../domain/purlin/purlin_row.dart';
import '../../../domain/purlins/purlin_section.dart';
import '../../../domain/steel/cost_matrix.dart';
import '../../../domain/steel/steel_calculator.dart';
import '../../../domain/steel/steel_rates.dart';
import '../../../domain/steel/steel_row.dart';
import '../../../domain/steel/steel_section.dart';

enum ExportSection {
  overview,
  projectTonnage,
  purlins,
  additionalItems,
  extraCosts,
}

/// A consistent, calculated snapshot for the PDF and Excel reports.
///
/// It reads saved rows and uses the same calculators/rate matrix as the live
/// project summary, so both export formats contain the same totals.
class ExportProjectData {
  final Project project;
  final String projectKey;
  final List<List<Object?>> steelRows;
  final List<List<Object?>> purlinRows;
  final List<List<Object?>> additionalItemRows;
  final List<List<Object?>> extraCostRows;
  final double steelMassIncludingW;
  final double steelTotal;
  final double purlinTotal;
  final double additionalItemsTotal;
  final double extraCostsTotal;

  const ExportProjectData({
    required this.project,
    required this.projectKey,
    required this.steelRows,
    required this.purlinRows,
    required this.additionalItemRows,
    required this.extraCostRows,
    required this.steelMassIncludingW,
    required this.steelTotal,
    required this.purlinTotal,
    required this.additionalItemsTotal,
    required this.extraCostsTotal,
  });

  double get total =>
      steelTotal + purlinTotal + additionalItemsTotal + extraCostsTotal;
}

class ExportReportData {
  final List<ExportProjectData> projects;

  const ExportReportData(this.projects);

  static Future<ExportReportData> load(
    WidgetRef ref, {
    String? projectKey,
  }) async {
    final allProjects = await ref.read(watchProjectsProvider.future);
    final selectedProjects = projectKey == null
        ? allProjects
        : allProjects
              .where((project) => _keyFor(project) == projectKey)
              .toList();
    final steelSections = await ref.read(steelSectionsProvider.future);
    final purlinSections = await ref.read(purlinSectionsProvider.future);
    final costMatrix = await ref.read(costMatrixProvider.future);

    final result = <ExportProjectData>[];
    for (final project in selectedProjects) {
      result.add(
        await _loadProject(
          ref,
          project,
          steelSections,
          purlinSections,
          costMatrix,
        ),
      );
    }
    return ExportReportData(result);
  }

  static String _keyFor(Project project) => project.projectKey ?? project.id;

  static Future<ExportProjectData> _loadProject(
    WidgetRef ref,
    Project project,
    List<SteelSection> steelSections,
    List<PurlinSection> purlinSections,
    CostMatrix costMatrix,
  ) async {
    final key = _keyFor(project);
    final values = await Future.wait<dynamic>([
      ref.read(steelRowsProvider(key).future),
      ref.read(steelRatesProvider(key).future),
      ref.read(purlinRowsProvider(key).future),
      ref.read(additionalItemRowsProvider(key).future),
      ref.read(extraCostRowsProvider(key).future),
    ]);
    final steelSourceRows = values[0] as List<SteelRow>;
    final steelRates = values[1] as SteelRates;
    final purlinSourceRows = values[2] as List<PurlinRow>;
    final additionalSourceRows = values[3] as List<AdditionalItemRow>;
    final extraCostSourceRows = values[4] as List<ExtraCostRow>;

    final baseRates = <String, double>{
      'weldAllowance': project.weldAllowanceMultiplier ?? 1.15,
      'processing': project.processingRate ?? 350.0,
      'totalHrs': project.totalHrsMultiplier ?? 20.0,
      'indirect': project.indirectCostRate ?? 450.0,
      'installationCost': project.installationCostRate ?? 0.0,
      'installationMargin': project.installationCategory == 'CC3' ? 0.15 : 0.0,
    };

    double preliminaryMass = 0;
    for (final row in steelSourceRows) {
      final section = _steelSection(
        steelSections,
        row.inputs[SteelRow.steelSection],
      );
      if (section == null) continue;
      preliminaryMass += _number(
        SteelCalculator.calculate(
          inputs: row.inputs,
          section: section,
          rates: steelRates,
          projectRates: baseRates,
        ).mass,
      );
    }

    final selectedBand = costMatrix.bandFor(preliminaryMass);
    final steelProjectRates = <String, double>{
      ...baseRates,
      'processing': selectedBand.rate('processingCost'),
      'indirect': selectedBand.rate('indirectCost'),
      'fabricationRate': selectedBand.rate('fabricationCost'),
      'hrsRate': selectedBand.rate('hrsRate'),
      'zpRate': selectedBand.rate('zp'),
      'hdgRate': selectedBand.rate('hdg'),
      'threeCoatRate': selectedBand.rate('threeCoat'),
      'fireRatingRate': selectedBand.rate('fireRating'),
      'installationCost': selectedBand.rate('installationCost'),
      'installationMarginRate': selectedBand.rate('installationMargins'),
      'overallProfitMarginRate': selectedBand.rate('overallProfitMargins'),
    };

    var steelMassIncludingW = 0.0;
    var steelSubtotal = 0.0;
    final steelRows = <List<Object?>>[];
    for (final row in steelSourceRows) {
      final section = _steelSection(
        steelSections,
        row.inputs[SteelRow.steelSection],
      );
      if (section == null) continue;
      final calculated = SteelCalculator.calculate(
        inputs: row.inputs,
        section: section,
        rates: steelRates,
        projectRates: steelProjectRates,
      );
      final material = _number(calculated.materialCostTotal);
      final coating =
          _number(calculated.coat1) +
          _number(calculated.coat2) +
          _number(calculated.coat3) +
          _number(calculated.galv);
      final indirect = _number(calculated.indirectCosts);
      final cost = _number(calculated.costTotal);
      steelMassIncludingW += _number(calculated.massIncW);
      steelSubtotal += cost;
      steelRows.add([
        row.buildingLabel ?? '',
        row.inputs[SteelRow.memberId] ?? '',
        row.inputs[SteelRow.drgNo] ?? '',
        row.inputs[SteelRow.rev] ?? '',
        row.inputs[SteelRow.steelSection] ?? '',
        row.inputs[SteelRow.treatment] ?? '',
        _parse(row.inputs[SteelRow.qty]),
        _parse(row.inputs[SteelRow.unitLength]),
        _number(calculated.mass),
        _number(calculated.massIncW),
        material,
        _number(calculated.processingCost),
        _number(calculated.fabricationCost),
        coating,
        indirect,
        _number(calculated.delivery),
        _number(calculated.installCost),
        cost,
      ]);
    }
    final deliveryLoadSize = steelRates.loadSize > 0
        ? steelRates.loadSize
        : 8.0;
    final steelTransport = steelMassIncludingW > 0
        ? (steelMassIncludingW / deliveryLoadSize).ceil() *
              (steelRates.delivery + steelRates.painterTransport)
        : 0.0;
    final steelTotal = steelSubtotal + steelTransport;
    if (steelRows.isNotEmpty && steelTransport != 0) {
      steelRows.add([
        '',
        '',
        '',
        '',
        'Transport',
        '',
        null,
        null,
        null,
        null,
        null,
        null,
        null,
        null,
        null,
        steelTransport,
        null,
        steelTransport,
      ]);
    }

    final purlinRows = <List<Object?>>[];
    var purlinTotal = 0.0;
    for (final row in purlinSourceRows) {
      final sectionName = row.inputs[PurlinRow.section] ?? '';
      final section = _purlinSection(purlinSections, sectionName);
      if (section == null) continue;
      final calculated = PurlinCalculator.calculateFromPurlinSection(
        inputs: row.inputs,
        section: section,
        projectSettings: const {'purlinFactor': 1.10, 'installRate': 10.0},
      );
      if (calculated.totalCost == null) continue;
      final total = calculated.totalCost!;
      purlinTotal += total;
      purlinRows.add([
        row.buildingLabel ?? '',
        row.inputs[PurlinRow.ser] ?? '',
        row.inputs[PurlinRow.drg] ?? '',
        row.inputs[PurlinRow.rev] ?? '',
        row.inputs[PurlinRow.location] ?? '',
        row.inputs[PurlinRow.partNo] ?? '',
        sectionName,
        _parse(row.inputs[PurlinRow.spacing]),
        _parse(row.inputs[PurlinRow.span]),
        _parse(row.inputs[PurlinRow.length]),
        calculated.qty is num
            ? calculated.qty
            : row.inputs[PurlinRow.qtyManual] ?? '',
        calculated.totalLM,
        calculated.wastageLM,
        calculated.dollarPerM,
        calculated.supplyCost,
        calculated.installRate,
        calculated.installationCost,
        total,
      ]);
    }

    final additionalRows = <List<Object?>>[];
    var additionalItemsTotal = 0.0;
    for (final row in additionalSourceRows) {
      final inputs = row.inputs;
      final calculated = AdditionalItemCalculator.calculate(inputs: inputs);
      final total = calculated.cost ?? 0.0;
      final quantity = calculated.qty ?? 0.0;
      if (quantity <= 0 && total <= 0) continue;
      additionalItemsTotal += total;
      additionalRows.add([
        row.buildingLabel ?? '',
        inputs['categoryNumber'] ?? '',
        inputs['code'] ?? '',
        inputs['name'] ?? inputs['section'] ?? inputs['partNo'] ?? '',
        quantity,
        calculated.rate ?? 0.0,
        total,
      ]);
    }

    final extraCostRows = <List<Object?>>[];
    var extraCostsTotal = 0.0;
    for (final row in extraCostSourceRows) {
      final calculated = ExtraCostCalculator.calculate(inputs: row.inputs);
      final total = calculated.totalCost ?? 0.0;
      if (total <= 0 && (calculated.quantity ?? 0) <= 0) continue;
      extraCostsTotal += total;
      final catalogItem = row.inputs.containsKey(ExtraCostRow.catalogItemId);
      extraCostRows.add([
        row.buildingLabel ?? '',
        calculated.category ?? 'Other',
        row.inputs[ExtraCostRow.serial] ?? '',
        calculated.itemName ?? 'Other extra costs',
        calculated.uom ?? '',
        calculated.quantity ?? 1.0,
        calculated.rate ?? total,
        calculated.markupMultiplier ?? (catalogItem ? 1.08 : 1.0),
        calculated.netRate ?? total,
        total,
      ]);
    }

    return ExportProjectData(
      project: project,
      projectKey: key,
      steelRows: steelRows,
      purlinRows: purlinRows,
      additionalItemRows: additionalRows,
      extraCostRows: extraCostRows,
      steelMassIncludingW: steelMassIncludingW,
      steelTotal: steelTotal,
      purlinTotal: purlinTotal,
      additionalItemsTotal: additionalItemsTotal,
      extraCostsTotal: extraCostsTotal,
    );
  }

  static SteelSection? _steelSection(
    List<SteelSection> sections,
    String? name,
  ) {
    for (final section in sections) {
      if (section.designation == name) return section;
    }
    return null;
  }

  static PurlinSection? _purlinSection(
    List<PurlinSection> sections,
    String name,
  ) {
    for (final section in sections) {
      if (section.section == name) return section;
    }
    return null;
  }

  static double _number(dynamic value) => value is num ? value.toDouble() : 0.0;

  static dynamic _parse(String? value) {
    final number = double.tryParse((value ?? '').replaceAll(',', '').trim());
    return number ?? value ?? '';
  }
}
