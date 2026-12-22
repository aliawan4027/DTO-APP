import 'calculated_purlin_row.dart';
import 'purlin_row.dart';
import 'purlin_section.dart';
import '../steel/steel_section.dart';
import '../purlins/purlin_section.dart' as admin_purlin;

/// Pure Dart calculator for purlin calculations
class PurlinCalculator {
  /// Parse a numeric string
  static double _parseNumber(String? value) {
    if (value == null || value.isEmpty) return 0;
    final cleaned = value
        .replaceAll(RegExp(r'[\$,%\s]'), '')
        .replaceAll(',', '');
    return double.tryParse(cleaned) ?? 0;
  }

  /// Calculate one purlin row using PurlinSection (from Admin Purlin Management)
  /// This is the NEWEST method that uses purlin-specific section data
  static CalculatedPurlinRow calculateFromPurlinSection({
    required Map<String, String> inputs,
    required admin_purlin.PurlinSection? section,
    Map<String, double>? projectSettings,
  }) {
    final needsHints = <String, String>{};

    // Parse inputs
    final spacing = _parseNumber(inputs[PurlinRow.spacing]);
    final span = _parseNumber(inputs[PurlinRow.span]);
    final length = _parseNumber(inputs[PurlinRow.length]);
    final qtyManualStr = inputs[PurlinRow.qtyManual] ?? '';
    final qtyManual = qtyManualStr.isEmpty ? null : int.tryParse(qtyManualStr);

    // Project settings
    final installRatePerLM = projectSettings?['installRate'] ?? 10.0;
    final purlinFactor = projectSettings?['purlinFactor'] ?? 1.0;

    // Check section
    if (section == null) {
      needsHints['KG/M'] = 'Section';
      needsHints[r'$/M'] = 'Section';
      final manualQty = qtyManual != null && qtyManual > 0 ? qtyManual : null;
      final autoQty = spacing > 0 && span > 0
          ? (span / spacing).ceil() + 1
          : null;
      return CalculatedPurlinRow(
        section: inputs[PurlinRow.section] ?? '',
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: length > 0 ? length : null,
        qtyManual: qtyManual,
        qty: autoQty ?? manualQty,
        qtyIsAuto: autoQty != null,
        needsHints: needsHints,
      );
    }

    // Use PurlinSection data from admin
    final kgPerM = section.kgm;
    final dollarPerM = section.costPerLm;

    // Determine Qty (AUTO or manual)
    int? qty;
    bool qtyIsAuto = false;

    if (spacing > 0 && span > 0) {
      // AUTO mode
      qty = (span / spacing).ceil() + 1;
      qtyIsAuto = true;
    } else if (qtyManual != null && qtyManual > 0) {
      // Manual mode
      qty = qtyManual;
      qtyIsAuto = false;
    } else {
      // Cannot determine Qty
      needsHints['Qty'] = spacing == 0 && span == 0
          ? 'Spacing & Span (or enter Qty manually)'
          : 'Spacing & Span';
      return CalculatedPurlinRow(
        section: section.section,
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: length > 0 ? length : null,
        qtyManual: qtyManual,
        qty: null,
        qtyIsAuto: false,
        kgPerM: kgPerM,
        dollarPerM: dollarPerM,
        needsHints: needsHints,
      );
    }

    // Check length
    if (length <= 0) {
      needsHints['Total LM'] = 'Length';
      needsHints['Weight'] = 'Length';
      needsHints['Supply Cost'] = 'Length';
      return CalculatedPurlinRow(
        section: section.section,
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: null,
        qtyManual: qtyManual,
        qty: qty,
        qtyIsAuto: qtyIsAuto,
        kgPerM: kgPerM,
        dollarPerM: dollarPerM,
        needsHints: needsHints,
      );
    }

    // Calculate derived values
    final baseLM = (qty * length).toDouble();
    final totalLM = baseLM * purlinFactor;
    final wastageLM = totalLM - baseLM;
    final weightKg = totalLM * kgPerM;
    final supplyCost = totalLM * dollarPerM;
    final installationCost = totalLM * installRatePerLM;
    final totalCost = supplyCost + installationCost;

    return CalculatedPurlinRow(
      section: section.section,
      spacing: spacing > 0 ? spacing : null,
      span: span > 0 ? span : null,
      length: length,
      qtyManual: qtyManual,
      qty: qty,
      qtyIsAuto: qtyIsAuto,
      kgPerM: kgPerM,
      totalLM: totalLM,
      wastageLM: wastageLM,
      dollarPerM: dollarPerM,
      weightKg: weightKg,
      supplyCost: supplyCost,
      installRate: installRatePerLM,
      installationCost: installationCost,
      totalCost: totalCost,
      needsHints: needsHints,
    );
  }

  /// Calculate one purlin row using SteelSection (from Steel Rate Card)
  /// This is the NEW method that uses the shared Steel Section data
  static CalculatedPurlinRow calculateFromSteelSection({
    required Map<String, String> inputs,
    required SteelSection? section,
    Map<String, double>? projectSettings,
  }) {
    final needsHints = <String, String>{};

    // Parse inputs
    final spacing = _parseNumber(inputs[PurlinRow.spacing]);
    final span = _parseNumber(inputs[PurlinRow.span]);
    final length = _parseNumber(inputs[PurlinRow.length]);
    final qtyManualStr = inputs[PurlinRow.qtyManual] ?? '';
    final qtyManual = qtyManualStr.isEmpty ? null : int.tryParse(qtyManualStr);

    // Project settings
    final installRatePerLM = projectSettings?['installRate'] ?? 10.0;

    // Check section
    if (section == null) {
      needsHints['KG/M'] = 'Section';
      needsHints[r'$/M'] = 'Section';
      return CalculatedPurlinRow(
        section: inputs[PurlinRow.section] ?? '',
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: length > 0 ? length : null,
        qtyManual: qtyManual,
        qty: null,
        qtyIsAuto: false,
        needsHints: needsHints,
      );
    }

    // Use SteelSection data
    final kgPerM = section.kgPerM;
    // For purlin supply rate, we'll use the steel rate per tonne converted to per meter
    // Supply rate per meter = (rate per tonne / 1000) * kg per meter
    final dollarPerM = (section.ratePerTonne / 1000) * kgPerM;

    // Determine Qty (AUTO or manual)
    int? qty;
    bool qtyIsAuto = false;

    if (spacing > 0 && span > 0) {
      // AUTO mode
      qty = (span / spacing).ceil() + 1;
      qtyIsAuto = true;
    } else if (qtyManual != null && qtyManual > 0) {
      // Manual mode
      qty = qtyManual;
      qtyIsAuto = false;
    } else {
      // Cannot determine Qty
      needsHints['Qty'] = spacing == 0 && span == 0
          ? 'Spacing & Span (or enter Qty manually)'
          : 'Spacing & Span';
      return CalculatedPurlinRow(
        section: section.designation,
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: length > 0 ? length : null,
        qtyManual: qtyManual,
        qty: null,
        qtyIsAuto: false,
        kgPerM: kgPerM,
        dollarPerM: dollarPerM,
        needsHints: needsHints,
      );
    }

    // Check length
    if (length <= 0) {
      needsHints['Total LM'] = 'Length';
      needsHints['Weight'] = 'Length';
      needsHints['Supply Cost'] = 'Length';
      return CalculatedPurlinRow(
        section: section.designation,
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: null,
        qtyManual: qtyManual,
        qty: qty,
        qtyIsAuto: qtyIsAuto,
        kgPerM: kgPerM,
        dollarPerM: dollarPerM,
        needsHints: needsHints,
      );
    }

    // Calculate derived values
    final totalLM = (qty * length).toDouble();
    final weightKg = totalLM * kgPerM;
    final supplyCost = totalLM * dollarPerM;
    final installationCost = totalLM * installRatePerLM;
    final totalCost = supplyCost + installationCost;

    return CalculatedPurlinRow(
      section: section.designation,
      spacing: spacing > 0 ? spacing : null,
      span: span > 0 ? span : null,
      length: length,
      qtyManual: qtyManual,
      qty: qty,
      qtyIsAuto: qtyIsAuto,
      kgPerM: kgPerM,
      totalLM: totalLM,
      dollarPerM: dollarPerM,
      weightKg: weightKg,
      supplyCost: supplyCost,
      installRate: installRatePerLM,
      installationCost: installationCost,
      totalCost: totalCost,
      needsHints: needsHints,
    );
  }

  /// Calculate one purlin row
  /// projectSettings: { 'purlinFactor': 1.10, 'installRate': 10.0 }
  static CalculatedPurlinRow calculate({
    required Map<String, String> inputs,
    required PurlinSection? section,
    Map<String, double>? projectSettings,
  }) {
    final needsHints = <String, String>{};

    // Parse inputs
    final spacing = _parseNumber(inputs[PurlinRow.spacing]);
    final span = _parseNumber(inputs[PurlinRow.span]);
    final length = _parseNumber(inputs[PurlinRow.length]);
    final qtyManualStr = inputs[PurlinRow.qtyManual] ?? '';
    final qtyManual = qtyManualStr.isEmpty ? null : int.tryParse(qtyManualStr);

    // Project settings
    final installRatePerLM = projectSettings?['installRate'] ?? 10.0;

    // Check section
    if (section == null) {
      needsHints['KG/M'] = 'Section';
      needsHints[r'$/M'] = 'Section';
      return CalculatedPurlinRow(
        section: inputs[PurlinRow.section] ?? '',
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: length > 0 ? length : null,
        qtyManual: qtyManual,
        qty: null,
        qtyIsAuto: false,
        needsHints: needsHints,
      );
    }

    final kgPerM = section.kgPerM;
    final dollarPerM = section.supplyRatePerM;

    // Determine Qty (AUTO or manual)
    int? qty;
    bool qtyIsAuto = false;

    if (spacing > 0 && span > 0) {
      // AUTO mode
      qty = (span / spacing).ceil() + 1;
      qtyIsAuto = true;
    } else if (qtyManual != null && qtyManual > 0) {
      // Manual mode
      qty = qtyManual;
      qtyIsAuto = false;
    } else {
      // Cannot determine Qty
      needsHints['Qty'] = spacing == 0 && span == 0
          ? 'Spacing & Span (or enter Qty manually)'
          : 'Spacing & Span';
      return CalculatedPurlinRow(
        section: section.designation,
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: length > 0 ? length : null,
        qtyManual: qtyManual,
        qty: null,
        qtyIsAuto: false,
        kgPerM: kgPerM,
        dollarPerM: dollarPerM,
        needsHints: needsHints,
      );
    }

    // Check length
    if (length <= 0) {
      needsHints['Total LM'] = 'Length';
      needsHints['Weight'] = 'Length';
      needsHints['Supply Cost'] = 'Length';
      return CalculatedPurlinRow(
        section: section.designation,
        spacing: spacing > 0 ? spacing : null,
        span: span > 0 ? span : null,
        length: null,
        qtyManual: qtyManual,
        qty: qty,
        qtyIsAuto: qtyIsAuto,
        kgPerM: kgPerM,
        dollarPerM: dollarPerM,
        needsHints: needsHints,
      );
    }

    // Calculate derived values
    final totalLM = (qty * length).toDouble();
    final weightKg = totalLM * kgPerM;
    final supplyCost = totalLM * dollarPerM;
    final installationCost = totalLM * installRatePerLM;
    final totalCost = supplyCost + installationCost;

    return CalculatedPurlinRow(
      section: section.designation,
      spacing: spacing > 0 ? spacing : null,
      span: span > 0 ? span : null,
      length: length,
      qtyManual: qtyManual,
      qty: qty,
      qtyIsAuto: qtyIsAuto,
      kgPerM: kgPerM,
      totalLM: totalLM,
      dollarPerM: dollarPerM,
      weightKg: weightKg,
      supplyCost: supplyCost,
      installRate: installRatePerLM,
      installationCost: installationCost,
      totalCost: totalCost,
      needsHints: needsHints,
    );
  }
}
