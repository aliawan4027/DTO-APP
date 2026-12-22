import 'additional_item_row.dart';
import 'calculated_additional_item_row.dart';

class AdditionalItemCalculator {
  static CalculatedAdditionalItemRow calculate({
    required Map<String, String> inputs,
  }) {
    // Parse inputs
    final groutingStr = inputs[AdditionalItemRow.groutingCost] ?? '';
    final hdBoltsStr = inputs[AdditionalItemRow.hdBoltsCost] ?? '';
    final chemsetStr = inputs[AdditionalItemRow.chemsetCost] ?? '';
    final qtyStr = inputs[AdditionalItemRow.qty] ?? inputs['quantity'] ?? '';
    final rateStr = inputs[AdditionalItemRow.rate] ?? '';
    final savedCostStr = inputs['cost'] ?? '';

    final groutingCost = double.tryParse(groutingStr);
    final hdBoltsCost = double.tryParse(hdBoltsStr);
    final chemsetCost = double.tryParse(chemsetStr);
    final qty = double.tryParse(qtyStr);
    final rate = double.tryParse(rateStr);
    final savedCost = double.tryParse(savedCostStr);

    // Calculate cost = (Grouting + HD Bolts + Chemset) + (Qty × Rate)
    double? cost;
    final topCosts =
        (groutingCost ?? 0.0) + (hdBoltsCost ?? 0.0) + (chemsetCost ?? 0.0);
    final itemCost = (qty != null && rate != null) ? (qty * rate) : 0.0;
    // Additional Costs rows persist their already calculated total under
    // `cost` and use `quantity` rather than the legacy calculator keys.
    cost = savedCost ?? (topCosts + itemCost);

    return CalculatedAdditionalItemRow(qty: qty, rate: rate, cost: cost);
  }
}
