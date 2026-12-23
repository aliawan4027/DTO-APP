import '../extra_cost/extra_cost_row.dart';
import '../additional_item/additional_item_row.dart';
import 'tender_summary.dart';

class SummarySourceItem {
  final String name;
  final String unit;
  final double quantity;
  final double cost;
  const SummarySourceItem(this.name, this.unit, this.quantity, this.cost);
}

/// Combined summary across Steel, Purlins, and Additional Items for the entire project
class ProjectSummary {
  final Map<String, List<SummarySourceItem>> sourceItems;
  final TenderSummary? tenderSummary;
  final List<ExtraCostRow> extraCostRows;
  final List<AdditionalItemRow> additionalItemRows;
  // Steel totals
  final double steelMass;
  final double steelMassIncludingW;
  final double steelCost;
  final double steelProcessingFabrication;
  final double steelSurfaceCoating;
  final double steelIndirectCost;
  final double steelTransport;
  final double steelTotal;

  // Purlins totals
  final double purlinsLM;
  final double purlinsCost;
  final double purlinsInstallRate;
  final double purlinsInstallationCost;
  final double purlinsWastageLM;
  final double purlinWastagePercent;
  final double purlinsTotal;

  // Additional Items totals
  final double additionalItemsCost;
  final double additionalItemsTotal;

  // Extra Costs
  final double extraCostTotal;

  // Grand totals
  final double materialsCost;
  final double laborCost;
  final double totalCost;
  final String tonnageCategory;
  final Map<String, double> matrixRates;

  const ProjectSummary({
    this.sourceItems = const {},
    this.tenderSummary,
    this.extraCostRows = const [],
    this.additionalItemRows = const [],
    required this.steelMass,
    this.steelMassIncludingW = 0,
    required this.steelCost,
    this.steelProcessingFabrication = 0,
    this.steelSurfaceCoating = 0,
    this.steelIndirectCost = 0,
    this.steelTransport = 0,
    required this.steelTotal,
    required this.purlinsLM,
    required this.purlinsCost,
    this.purlinsInstallRate = 10,
    this.purlinsInstallationCost = 0,
    this.purlinsWastageLM = 0,
    this.purlinWastagePercent = 10,
    required this.purlinsTotal,
    required this.additionalItemsCost,
    required this.additionalItemsTotal,
    required this.extraCostTotal,
    required this.materialsCost,
    required this.laborCost,
    required this.totalCost,
    this.tonnageCategory = 'V-LOW',
    this.matrixRates = const {},
  });

  /// Create empty summary
  factory ProjectSummary.empty() => const ProjectSummary(
    steelMass: 0,
    steelCost: 0,
    steelTotal: 0,
    purlinsLM: 0,
    purlinsCost: 0,
    purlinsTotal: 0,
    additionalItemsCost: 0,
    additionalItemsTotal: 0,
    extraCostTotal: 0,
    materialsCost: 0,
    laborCost: 0,
    totalCost: 0,
  );

  /// Combine multiple summaries
  factory ProjectSummary.combine({
    Map<String, List<SummarySourceItem>> sourceItems = const {},
    TenderSummary? tenderSummary,
    List<ExtraCostRow> extraCostRows = const [],
    List<AdditionalItemRow> additionalItemRows = const [],
    required double steelMass,
    double steelMassIncludingW = 0,
    required double steelCost,
    double steelProcessingFabrication = 0,
    double steelSurfaceCoating = 0,
    double steelIndirectCost = 0,
    double steelTransport = 0,
    required double steelTotal,
    required double purlinsLM,
    required double purlinsCost,
    double purlinsInstallRate = 10,
    double purlinsInstallationCost = 0,
    double purlinsWastageLM = 0,
    double purlinWastagePercent = 10,
    required double purlinsTotal,
    required double additionalItemsCost,
    required double additionalItemsTotal,
    required double extraCostTotal,
    String tonnageCategory = 'V-LOW',
    Map<String, double> matrixRates = const {},
  }) {
    final materialsCost = steelCost + purlinsCost + additionalItemsCost;
    final laborCost = (steelTotal - steelCost) + (purlinsTotal - purlinsCost);
    final totalCost =
        steelCost +
        purlinsCost +
        laborCost +
        additionalItemsTotal +
        extraCostTotal;

    return ProjectSummary(
      sourceItems: Map.unmodifiable({
        for (final entry in sourceItems.entries)
          entry.key: List<SummarySourceItem>.unmodifiable(entry.value),
      }),
      tenderSummary: tenderSummary,
      extraCostRows: List.unmodifiable(extraCostRows),
      additionalItemRows: List.unmodifiable(additionalItemRows),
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
      purlinsInstallRate: purlinsInstallRate,
      purlinsInstallationCost: purlinsInstallationCost,
      purlinsWastageLM: purlinsWastageLM,
      purlinWastagePercent: purlinWastagePercent,
      purlinsTotal: purlinsTotal,
      additionalItemsCost: additionalItemsCost,
      additionalItemsTotal: additionalItemsTotal,
      extraCostTotal: extraCostTotal,
      materialsCost: materialsCost,
      laborCost: laborCost,
      totalCost: totalCost,
      tonnageCategory: tonnageCategory,
      matrixRates: Map.unmodifiable(matrixRates),
    );
  }
}
