class CalculatedExtraCostRow {
  final double? wastageHrsPercent;
  final double? connectionAllowancePercent;
  final double? extraHandlingAllowancePercent;
  final double? parkingCost;
  final double? travellingCost;
  final double? boardingLodgingCost;
  final double? pmVisitsCost;
  final double? overallProfitMarginPercent;
  final double? totalCost;
  final String? itemName;
  final String? category;
  final String? uom;
  final double? quantity;
  final double? rate;
  final double? markupMultiplier;
  final double? netRate;

  const CalculatedExtraCostRow({
    this.wastageHrsPercent,
    this.connectionAllowancePercent,
    this.extraHandlingAllowancePercent,
    this.parkingCost,
    this.travellingCost,
    this.boardingLodgingCost,
    this.pmVisitsCost,
    this.overallProfitMarginPercent,
    this.totalCost,
    this.itemName,
    this.category,
    this.uom,
    this.quantity,
    this.rate,
    this.markupMultiplier,
    this.netRate,
  });
}
