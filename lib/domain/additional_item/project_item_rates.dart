import 'additional_item_row.dart';
import 'cost_category.dart';

/// Apply the project's shared rates to saved catalog quantities.
Map<String, String> projectItemRateInputs(
  AdditionalItemRow row,
  Map<String, double> overrides,
) {
  final category = int.tryParse(row.inputs['categoryNumber'] ?? '');
  if (category == null || category < 1 || category > 5 || overrides.isEmpty) {
    return row.inputs;
  }
  var rate = overrides[row.id];
  if (rate == null) {
    for (final item in CostCategory.getDefaultItems(category)) {
      if (item.code == row.inputs['code']) {
        rate = overrides[item.id];
        break;
      }
    }
  }
  if (rate == null) return row.inputs;
  final inputs = {...row.inputs, 'rate': rate.toString()};
  // Catalog rows store a cached cost. Recalculate it from the shared rate.
  if (inputs.containsKey('quantity')) {
    final quantity = double.tryParse(inputs['quantity'] ?? '') ?? 0;
    inputs['cost'] = (quantity * rate).toString();
  }
  return inputs;
}
