import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/steel/steel_calculator.dart';
import '../../domain/steel/project_summary_calculator.dart';
import '../../domain/steel/cost_matrix.dart';
import '../../domain/steel/steel_row.dart';
import '../../domain/steel/steel_section.dart';
import '../../domain/steel/steel_rates.dart';
import '../../domain/steel/calculated_row.dart';
import '../../domain/steel/tender_summary.dart';
import '../../domain/additional_item/project_item_rates.dart';
import '../../domain/purlin/purlin_calculator.dart';
import '../../domain/purlin/purlin_row.dart';
import '../../domain/additional_item/additional_item_calculator.dart';
import '../../domain/additional_item/additional_item_row.dart';
import '../../domain/extra_cost/extra_cost_calculator.dart';
import '../../domain/extra_cost/extra_cost_row.dart';
import '../../domain/purlins/purlin_section.dart';
import '../../data/models/project.dart';
import '../providers/project_provider.dart';
import '../providers/steel_providers.dart';
import '../providers/purlin_providers.dart';
import '../providers/additional_item_providers.dart';
import '../providers/extra_cost_providers.dart';
import '../providers/cost_matrix_provider.dart';

/// Inputs for the synchronous project summary calculation.
class ProjectSummaryParams {
  final String projectKey;
  final List<SteelRow> unsavedSteelRows;
  final List<PurlinRow> unsavedPurlinRows;
  final List<AdditionalItemRow> unsavedAdditionalItemRows;
  final List<ExtraCostRow> unsavedExtraCostRows;
  final double? purlinInstallRate;
  final double? purlinFactor;

  ProjectSummaryParams({
    required this.projectKey,
    List<SteelRow> unsavedSteelRows = const [],
    List<PurlinRow> unsavedPurlinRows = const [],
    List<AdditionalItemRow> unsavedAdditionalItemRows = const [],
    List<ExtraCostRow> unsavedExtraCostRows = const [],
    this.purlinInstallRate,
    this.purlinFactor,
  }) : unsavedSteelRows = List.unmodifiable(
         unsavedSteelRows.map(
           (row) => row.copyWith(
             inputs: Map<String, String>.unmodifiable(row.inputs),
           ),
         ),
       ),
       unsavedPurlinRows = List.unmodifiable(
         unsavedPurlinRows.map(
           (row) => row.copyWith(
             inputs: Map<String, String>.unmodifiable(row.inputs),
           ),
         ),
       ),
       unsavedAdditionalItemRows = List.unmodifiable(
         unsavedAdditionalItemRows.map(
           (row) => row.copyWith(
             inputs: Map<String, String>.unmodifiable(row.inputs),
           ),
         ),
       ),
       unsavedExtraCostRows = List.unmodifiable(
         unsavedExtraCostRows.map(
           (row) => row.copyWith(
             inputs: Map<String, String>.unmodifiable(row.inputs),
           ),
         ),
       );

  static bool _sameInputs(Map<String, String> a, Map<String, String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value || !b.containsKey(entry.key)) {
        return false;
      }
    }
    return true;
  }

  static bool _sameRows<T>(
    List<T> a,
    List<T> b,
    Map<String, String> Function(T) inputs,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_sameInputs(inputs(a[i]), inputs(b[i]))) return false;
    }
    return true;
  }

  static int _inputsHash(Map<String, String> inputs) {
    final keys = inputs.keys.toList()..sort();
    return Object.hashAll(keys.map((key) => Object.hash(key, inputs[key])));
  }

  static int _rowsHash<T>(
    List<T> rows,
    Map<String, String> Function(T) inputs,
  ) => Object.hashAll(rows.map((row) => _inputsHash(inputs(row))));

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectSummaryParams &&
          projectKey == other.projectKey &&
          purlinInstallRate == other.purlinInstallRate &&
          purlinFactor == other.purlinFactor &&
          _sameRows(
            unsavedSteelRows,
            other.unsavedSteelRows,
            (row) => row.inputs,
          ) &&
          _sameRows(
            unsavedPurlinRows,
            other.unsavedPurlinRows,
            (row) => row.inputs,
          ) &&
          _sameRows(
            unsavedAdditionalItemRows,
            other.unsavedAdditionalItemRows,
            (row) => row.inputs,
          ) &&
          _sameRows(
            unsavedExtraCostRows,
            other.unsavedExtraCostRows,
            (row) => row.inputs,
          );

  @override
  int get hashCode => Object.hash(
    projectKey,
    purlinInstallRate,
    purlinFactor,
    _rowsHash(unsavedSteelRows, (row) => row.inputs),
    _rowsHash(unsavedPurlinRows, (row) => row.inputs),
    _rowsHash(unsavedAdditionalItemRows, (row) => row.inputs),
    _rowsHash(unsavedExtraCostRows, (row) => row.inputs),
  );
}

/// Combines project streams and unsaved row inputs without an async reload.
///
/// Previously this was a FutureProvider and the summary widgets were keyed by
/// row counts. Typing changed the key, discarded the previous summary, and
/// showed a loading state again. This provider recomputes in the same frame
/// using cached stream values, so the summary stays mounted and updates live.
final projectSummaryProvider = Provider.autoDispose
    .family<AsyncValue<ProjectSummary>, ProjectSummaryParams>((ref, params) {
      final steelRowsAsync = ref.watch(steelRowsProvider(params.projectKey));
      final purlinRowsAsync = ref.watch(purlinRowsProvider(params.projectKey));
      final additionalRowsAsync = ref.watch(
        additionalItemRowsProvider(params.projectKey),
      );
      final extraCostsAsync = ref.watch(
        extraCostRowsProvider(params.projectKey),
      );
      final ratesAsync = ref.watch(steelRatesProvider(params.projectKey));
      final sectionsAsync = ref.watch(steelSectionsProvider);
      final purlinSectionsAsync = ref.watch(purlinSectionsProvider);
      final projectsAsync = ref.watch(watchProjectsProvider);
      final costMatrixAsync = ref.watch(costMatrixProvider);

      final asyncValues = <AsyncValue<dynamic>>[
        steelRowsAsync,
        purlinRowsAsync,
        additionalRowsAsync,
        extraCostsAsync,
        ratesAsync,
        sectionsAsync,
        purlinSectionsAsync,
        projectsAsync,
        costMatrixAsync,
      ];
      for (final value in asyncValues) {
        if (value.hasError) {
          return AsyncError(
            value.error!,
            value.stackTrace ?? StackTrace.current,
          );
        }
      }

      // valueOrNull keeps the last stream value available during refreshes.
      final steelRows = steelRowsAsync.valueOrNull;
      final purlinRows = purlinRowsAsync.valueOrNull;
      final additionalRows = additionalRowsAsync.valueOrNull;
      final extraCosts = extraCostsAsync.valueOrNull;
      final rates = ratesAsync.valueOrNull;
      final sections = sectionsAsync.valueOrNull;
      final purlinSections = purlinSectionsAsync.valueOrNull;
      final projects = projectsAsync.valueOrNull;
      final costMatrix = costMatrixAsync.valueOrNull;
      if (steelRows == null ||
          purlinRows == null ||
          additionalRows == null ||
          extraCosts == null ||
          rates == null ||
          sections == null ||
          purlinSections == null) {
        return const AsyncLoading();
      }
      if (costMatrix == null) return const AsyncLoading();
      if (projects == null) return const AsyncLoading();

      final project = projects.cast<Project?>().firstWhere(
        (candidate) => candidate?.projectKey == params.projectKey,
        orElse: () => null,
      );
      final projectRates = project == null
          ? null
          : <String, double>{
              if (project.massIncludingWMultiplier != null)
                'massIncludingW': project.massIncludingWMultiplier!,
              if (project.processingRate != null)
                'processing': project.processingRate!,
              if (project.totalHrsMultiplier != null)
                'totalHrs': project.totalHrsMultiplier!,
              if (project.fabricationComplexity != null)
                'fabricationComplexity': project.fabricationComplexity!,
              if (project.indirectCostRate != null)
                'indirect': project.indirectCostRate!,
            };

      try {
        final summary = _calculateProjectSummary(
          steelRows: steelRows,
          purlinRows: purlinRows,
          additionalRows: additionalRows,
          extraCosts: extraCosts,
          rates: rates,
          projectRates: projectRates,
          additionalRateOverrides:
              project?.additionalItemRateOverrides ?? const {},
          sections: sections,
          purlinSections: purlinSections,
          costMatrix: costMatrix,
          unsavedSteelRows: params.unsavedSteelRows,
          unsavedPurlinRows: params.unsavedPurlinRows,
          unsavedAdditionalRows: params.unsavedAdditionalItemRows,
          unsavedExtraCosts: params.unsavedExtraCostRows,
          purlinInstallRate:
              params.purlinInstallRate ?? project?.purlinInstallRate ?? 10,
          purlinFactor: params.purlinFactor ?? project?.purlinFactor ?? 1.10,
          tenderInputs: project?.tenderSummaryInputs ?? const {},
        );
        return AsyncData(summary);
      } catch (error, stackTrace) {
        return AsyncError(error, stackTrace);
      }
    });

ProjectSummary _calculateProjectSummary({
  required List<SteelRow> steelRows,
  required List<PurlinRow> purlinRows,
  required List<AdditionalItemRow> additionalRows,
  required List<ExtraCostRow> extraCosts,
  required SteelRates rates,
  required Map<String, double>? projectRates,
  required Map<String, double> additionalRateOverrides,
  required List<SteelSection> sections,
  required List<PurlinSection> purlinSections,
  required CostMatrix costMatrix,
  required List<SteelRow> unsavedSteelRows,
  required List<PurlinRow> unsavedPurlinRows,
  required List<AdditionalItemRow> unsavedAdditionalRows,
  required List<ExtraCostRow> unsavedExtraCosts,
  required double purlinInstallRate,
  required double purlinFactor,
  required Map<String, double> tenderInputs,
}) {
  final allSteelRows = [...steelRows, ...unsavedSteelRows];
  final allPurlinRows = [...purlinRows, ...unsavedPurlinRows];
  // Additional Costs rows keep a stable id per catalog item. When the user
  // edits an item already stored in Firebase, the unsaved copy replaces the
  // saved copy for the live total instead of counting it twice.
  final additionalRowsById = <String, AdditionalItemRow>{
    for (final row in additionalRows) row.id: row,
    for (final row in unsavedAdditionalRows) row.id: row,
  };
  final allAdditionalRows = additionalRowsById.values.toList();

  double steelMass = 0;
  double steelCost = 0;
  double steelTotal = 0;
  for (final row in allSteelRows) {
    final designation = row.inputs[SteelRow.steelSection];
    if (designation == null || designation.isEmpty) continue;
    SteelSection? section;
    for (final candidate in sections) {
      if (candidate.designation == designation) {
        section = candidate;
        break;
      }
    }
    if (section == null) continue;

    final calculated = SteelCalculator.calculate(
      inputs: row.inputs,
      section: section,
      rates: rates,
      projectRates: projectRates,
    );
    steelMass += _numericValue(calculated.mass);
    steelCost += _numericValue(calculated.materialCostTotal);
    steelTotal += _numericValue(calculated.costTotal);
  }

  final selectedBand = costMatrix.bandFor(steelMass);
  final selectedRates = <String, double>{
    for (final key in CostMatrix.rateKeys) key: selectedBand.rate(key),
  };

  // Rate changes from the admin cost matrix are applied to steel rows live.
  steelCost = 0;
  steelTotal = 0;
  final matrixProjectRates = <String, double>{
    ...?projectRates,
    'processing':
        projectRates?['processing'] ?? selectedRates['processingCost']!,
    'indirect': projectRates?['indirect'] ?? selectedRates['indirectCost']!,
    'fabricationRate': selectedBand.rate('fabricationCost'),
    'hrsRate': selectedBand.rate('hrsRate'),
    'fireRatingRate': selectedBand.rate('fireRating'),
    'installationMarginRate': selectedBand.rate('installationMargins'),
    'overallProfitMarginRate': selectedBand.rate('overallProfitMargins'),
  };
  double steelMassIncludingW = 0;
  final sourceItems = <String, List<SummarySourceItem>>{
    'Steel': [],
    'Purlins': [],
    'Additional Items': [],
    'Extra Costs': [],
  };
  String sourceName(String name, String? reference) =>
      reference == null || reference.trim().isEmpty
      ? name
      : '$name · ${reference.trim()}';
  final steelCalculations = <CalculatedRow>[];
  double steelProcessingFabrication = 0;
  double steelSurfaceCoating = 0;
  double steelIndirectCost = 0;
  for (final row in allSteelRows) {
    final designation = row.inputs[SteelRow.steelSection];
    if (designation == null || designation.isEmpty) continue;
    final section = sections.cast<SteelSection?>().firstWhere(
      (candidate) => candidate?.designation == designation,
      orElse: () => null,
    );
    if (section == null) continue;
    final calculated = SteelCalculator.calculate(
      inputs: row.inputs,
      section: section,
      rates: rates,
      projectRates: matrixProjectRates,
    );
    steelCalculations.add(calculated);
    sourceItems['Steel']!.add(
      SummarySourceItem(
        sourceName(designation, row.inputs[SteelRow.memberId]),
        'Ton',
        _numericValue(calculated.massIncW),
        _numericValue(calculated.costTotal),
      ),
    );
    steelMassIncludingW += _numericValue(calculated.massIncW);
    steelCost += _numericValue(calculated.materialCostTotal);
    steelTotal += _numericValue(calculated.costTotal);
    steelSurfaceCoating +=
        _numericValue(calculated.coat1) +
        _numericValue(calculated.coat2) +
        _numericValue(calculated.coat3) +
        _numericValue(calculated.galv);
    steelIndirectCost += _numericValue(calculated.indirectCosts);
  }

  // Keep the displayed cost rows additive: the processing/fabrication bucket
  // includes bolt, processing, fabrication, and manual rolling costs.
  steelProcessingFabrication =
      steelTotal - steelCost - steelSurfaceCoating - steelIndirectCost;

  final deliveryLoadSize = rates.loadSize > 0 ? rates.loadSize : 8.0;
  final steelLoads = steelMassIncludingW > 0
      ? (steelMassIncludingW / deliveryLoadSize).ceil()
      : 0;
  final steelTransport = steelLoads * (rates.delivery + rates.painterTransport);

  double purlinsLM = 0;
  double purlinsCost = 0;
  double purlinsInstallationCost = 0;
  double purlinsWastageLM = 0;
  double purlinsTotal = 0;
  double purlinsTons = 0;
  for (final row in allPurlinRows) {
    final sectionName = row.inputs[PurlinRow.section];
    if (sectionName == null || sectionName.isEmpty) continue;
    PurlinSection? section;
    for (final candidate in purlinSections) {
      if (candidate.section == sectionName) {
        section = candidate;
        break;
      }
    }
    if (section == null) continue;

    final calculated = PurlinCalculator.calculateFromPurlinSection(
      inputs: row.inputs,
      section: section,
      projectSettings: {
        'purlinFactor': purlinFactor,
        'installRate': purlinInstallRate,
      },
    );
    sourceItems['Purlins']!.add(
      SummarySourceItem(
        sourceName(sectionName, row.inputs[PurlinRow.partNo]),
        'LM',
        calculated.totalLM ?? 0,
        calculated.totalCost ?? 0,
      ),
    );
    purlinsLM += calculated.totalLM ?? 0;
    purlinsTons += (calculated.weightKg ?? 0) / 1000;
    purlinsCost += calculated.supplyCost ?? 0;
    purlinsInstallationCost += calculated.installationCost ?? 0;
    purlinsWastageLM += calculated.wastageLM ?? 0;
    purlinsTotal += calculated.totalCost ?? 0;
  }

  double additionalItemsCost = 0;
  final unsavedIds = unsavedAdditionalRows.map((row) => row.id).toSet();
  final effectiveAdditionalRows = <AdditionalItemRow>[];
  for (final row in allAdditionalRows) {
    final inputs = unsavedIds.contains(row.id)
        ? row.inputs
        : projectItemRateInputs(row, additionalRateOverrides);
    final calculated = AdditionalItemCalculator.calculate(inputs: inputs);
    sourceItems['Additional Items']!.add(
      SummarySourceItem(
        inputs['name'] ?? inputs[AdditionalItemRow.partNo] ?? 'Additional item',
        'Each',
        calculated.qty ?? 0,
        calculated.cost ?? 0,
      ),
    );
    effectiveAdditionalRows.add(row.copyWith(inputs: inputs));
    additionalItemsCost += calculated.cost ?? 0;
  }

  double extraCostTotal = 0;
  final allExtraCostRows = [...extraCosts, ...unsavedExtraCosts];
  for (final row in allExtraCostRows) {
    final calculated = ExtraCostCalculator.calculate(inputs: row.inputs);
    sourceItems['Extra Costs']!.add(
      SummarySourceItem(
        row.inputs[ExtraCostRow.itemName] ?? 'Extra cost',
        row.inputs[ExtraCostRow.uom] ?? 'Each',
        calculated.quantity ?? 0,
        calculated.totalCost ?? 0,
      ),
    );
    extraCostTotal += calculated.totalCost ?? 0;
  }

  return ProjectSummary.combine(
    sourceItems: sourceItems,
    tenderSummary: TenderSummary.build(
      steel: steelCalculations,
      purlinLM: purlinsLM,
      purlinTons: purlinsTons,
      purlinSupply: purlinsCost,
      purlinInstall: purlinsInstallationCost,
      additional: effectiveAdditionalRows,
      extra: allExtraCostRows,
      rates: rates,
      matrix: selectedRates,
      inputs: tenderInputs,
      offshoreInstallationRate: selectedBand.offshorePrice('installationCost'),
    ),
    extraCostRows: allExtraCostRows,
    additionalItemRows: effectiveAdditionalRows,
    steelMass: steelMass,
    steelMassIncludingW: steelMassIncludingW,
    steelCost: steelCost,
    steelProcessingFabrication: steelProcessingFabrication,
    steelSurfaceCoating: steelSurfaceCoating,
    steelIndirectCost: steelIndirectCost,
    steelTransport: steelTransport,
    steelTotal: steelTotal,
    purlinsLM: purlinsLM,
    purlinsCost: purlinsCost,
    purlinsInstallRate: purlinInstallRate,
    purlinsInstallationCost: purlinsInstallationCost,
    purlinsWastageLM: purlinsWastageLM,
    purlinWastagePercent: (purlinFactor - 1) * 100,
    purlinsTotal: purlinsTotal,
    additionalItemsCost: additionalItemsCost,
    additionalItemsTotal: additionalItemsCost,
    extraCostTotal: extraCostTotal,
    tonnageCategory: selectedBand.category,
    matrixRates: selectedRates,
  );
}

double _numericValue(dynamic value) => value is num ? value.toDouble() : 0;
