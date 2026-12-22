import 'extra_cost_row.dart';
import 'calculated_extra_cost_row.dart';

class ExtraCostCalculator {
  static CalculatedExtraCostRow calculate({
    required Map<String, String> inputs,
  }) {
    if (inputs.containsKey(ExtraCostRow.catalogItemId)) {
      final quantity =
          double.tryParse(inputs[ExtraCostRow.quantity] ?? '') ?? 0;
      final rate = double.tryParse(inputs[ExtraCostRow.rate] ?? '') ?? 0;
      final markup =
          double.tryParse(inputs[ExtraCostRow.markupMultiplier] ?? '') ?? 1.08;
      final netRate = (rate * markup).roundToDouble();
      return CalculatedExtraCostRow(
        itemName: inputs[ExtraCostRow.itemName],
        category: inputs[ExtraCostRow.category],
        uom: inputs[ExtraCostRow.uom],
        quantity: quantity,
        rate: rate,
        markupMultiplier: markup,
        netRate: netRate,
        totalCost: quantity * netRate,
      );
    }

    // Parse all inputs
    final wastageHrsStr = inputs[ExtraCostRow.wastageHrsPercent] ?? '';
    final connectionAllowanceStr =
        inputs[ExtraCostRow.connectionAllowancePercent] ?? '';
    final extraHandlingStr =
        inputs[ExtraCostRow.extraHandlingAllowancePercent] ?? '';
    final parkingStr = inputs[ExtraCostRow.parkingCost] ?? '';
    final travellingStr = inputs[ExtraCostRow.travellingCost] ?? '';
    final boardingLodgingStr = inputs[ExtraCostRow.boardingLodgingCost] ?? '';
    final pmVisitsStr = inputs[ExtraCostRow.pmVisitsCost] ?? '';
    final overallProfitMarginStr =
        inputs[ExtraCostRow.overallProfitMarginPercent] ?? '';

    final wastageHrsPercent = double.tryParse(wastageHrsStr);
    final connectionAllowancePercent = double.tryParse(connectionAllowanceStr);
    final extraHandlingAllowancePercent = double.tryParse(extraHandlingStr);
    final parkingCost = double.tryParse(parkingStr);
    final travellingCost = double.tryParse(travellingStr);
    final boardingLodgingCost = double.tryParse(boardingLodgingStr);
    final pmVisitsCost = double.tryParse(pmVisitsStr);
    final overallProfitMarginPercent = double.tryParse(overallProfitMarginStr);

    // Calculate total cost (sum of all cost fields, excluding percentages)
    double totalCost = 0.0;
    totalCost += parkingCost ?? 0.0;
    totalCost += travellingCost ?? 0.0;
    totalCost += boardingLodgingCost ?? 0.0;
    totalCost += pmVisitsCost ?? 0.0;

    return CalculatedExtraCostRow(
      wastageHrsPercent: wastageHrsPercent,
      connectionAllowancePercent: connectionAllowancePercent,
      extraHandlingAllowancePercent: extraHandlingAllowancePercent,
      parkingCost: parkingCost,
      travellingCost: travellingCost,
      boardingLodgingCost: boardingLodgingCost,
      pmVisitsCost: pmVisitsCost,
      overallProfitMarginPercent: overallProfitMarginPercent,
      totalCost: totalCost,
    );
  }
}
