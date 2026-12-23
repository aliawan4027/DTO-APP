import '../additional_item/additional_item_calculator.dart';
import '../additional_item/additional_item_row.dart';
import '../extra_cost/extra_cost_calculator.dart';
import '../extra_cost/extra_cost_row.dart';
import 'calculated_row.dart';
import 'steel_rates.dart';

class TenderLine {
  final String code;
  final String description;
  final String unit;
  final double quantity;
  final double rate;
  final double cost;
  final bool editable;

  const TenderLine(
    this.code,
    this.description,
    this.unit,
    this.quantity,
    this.rate,
    this.cost, {
    this.editable = false,
  });
}

class TenderSection {
  final String title;
  final List<TenderLine> lines;
  final double subtotal;
  final double margin;
  const TenderSection(this.title, this.lines, this.subtotal, this.margin);
  double get total => subtotal + margin;
}

class TenderSummary {
  static const offshoreFabricationKey = 'offshore.fabricationRate';
  static const offshoreInstallationKey = 'offshore.installationRate';
  final List<TenderSection> sections;
  final double steelTons;
  final double purlinTons;
  final List<double?> offshoreSectionTotals;
  final double? offshoreFabricationRate;
  final double? offshoreInstallationRate;
  const TenderSummary(
    this.sections,
    this.steelTons,
    this.purlinTons, {
    this.offshoreSectionTotals = const [],
    this.offshoreFabricationRate,
    this.offshoreInstallationRate,
  });
  double get total => sections.fold(0, (sum, section) => sum + section.total);
  bool get hasIncompleteOffshoreRates =>
      offshoreSectionTotals.length != sections.length ||
      offshoreSectionTotals.any((value) => value == null);

  /// Show the priced portion as soon as an offshore rate is entered.
  double? get offshoreTotal {
    if (offshoreSectionTotals.length != sections.length ||
        (hasIncompleteOffshoreRates &&
            offshoreFabricationRate == null &&
            offshoreInstallationRate == null)) {
      return null;
    }
    return offshoreSectionTotals.fold<double>(
      0,
      (sum, value) => sum + (value ?? 0),
    );
  }

  static TenderSummary build({
    required List<CalculatedRow> steel,
    required double purlinLM,
    required double purlinTons,
    required double purlinSupply,
    required double purlinInstall,
    required List<AdditionalItemRow> additional,
    required List<ExtraCostRow> extra,
    required SteelRates rates,
    required Map<String, double> matrix,
    required Map<String, double> inputs,
    double offshoreInstallationRate = 0,
  }) {
    final quantities = <String, double>{};
    final costs = <String, double>{};
    double number(dynamic value) => value is num ? value.toDouble() : 0;
    void add(String code, double qty, double cost) {
      quantities.update(code, (v) => v + qty, ifAbsent: () => qty);
      costs.update(code, (v) => v + cost, ifAbsent: () => cost);
    }

    double tons = 0;
    double coating = 0;
    for (final row in steel) {
      final mass = number(row.massIncW);
      tons += mass;
      final type = row.matType.toUpperCase();
      final group =
          type.contains('RHS') ||
              type.contains('PIPE') ||
              type.contains('SHS') ||
              type.contains('CHS')
          ? '2.02'
          : type == 'WB' || type == 'WC'
          ? '2.03'
          : '2.01';
      final material = number(row.materialCostTotal);
      add(group, mass, material);
      add(
        group == '2.01'
            ? '2.15'
            : group == '2.03'
            ? '2.16'
            : '2.17',
        mass * rates.waste / 100,
        material * rates.waste / 100,
      );
      add('1.01', mass, number(row.indirectCosts));
      add('2.04', mass, number(row.boltsCost));
      add('2.05', number(row.totalHours), number(row.fabricationCost));
      add('2.06', mass, number(row.processingCost));
      add('2.07', number(row.rollingCost) > 0 ? 1 : 0, number(row.rollingCost));
      for (final entry in {
        '2.08': number(row.coat1),
        '2.09': number(row.coat2),
        '2.10': number(row.coat3),
        '2.11': number(row.galv),
      }.entries) {
        if (entry.value > 0) add(entry.key, mass, entry.value);
        coating += entry.value;
      }
    }
    final handlingQuantity = tons <= 0
        ? 0.0
        : rates.handlingPerTonne
        ? tons
        : 1.0;
    add('2.18', handlingQuantity, handlingQuantity * rates.handling);
    add('2.26', coating, coating * rates.touchup / 100);
    add('4.01', purlinLM, purlinSupply);
    add('4.02', purlinLM, purlinInstall);

    // Existing manually entered costs are matched by description because the
    // calculator catalog and the tender sheet use different numbering.
    final manual = <String, List<double>>{};
    final other = <String, List<TenderLine>>{};
    void source(
      String name,
      double qty,
      double rate,
      double cost,
      String section,
      String id,
    ) {
      final n = name.toLowerCase();
      String? code;
      if (n.contains('as built') || n.contains('as-built'))
        code = '1.02';
      else if (n.contains('prelimin'))
        code = '1.03';
      else if (n.contains('wide') && n.contains('load'))
        code = '2.14';
      else if (n.contains('transport') &&
          (n.contains('galvaniz') || n.contains('painter')))
        code = '2.13';
      else if (n.contains('normal load'))
        code = '2.12';
      else if (n.contains('handling') && (qty != 0 || cost != 0))
        code = '2.18';
      else if (n.contains('rolling') || n.contains('precamber'))
        code = '2.21';
      else if (n.contains('site weld') && n.contains('test'))
        code = '2.23';
      else if (n.contains('welding test'))
        code = '2.22';
      else if (n.contains('qa certificate'))
        code = '2.24';
      else if (n.contains('double dipping') ||
          n.contains('double dip surcharge'))
        code = '2.25';
      else if (n.contains('bending') || n.contains('pressing'))
        code = '2.19';
      else if (n.contains('machining'))
        code = '2.20';
      else if (n.contains('erection') && n.contains('installation'))
        code = '3.01';
      if (code == null && section == '5') {
        const scopeNames = {
          'chemset': '5.01',
          'timber strut': '5.02',
          'grating': '5.03',
          'handrail': '5.04',
          'turnbuckle': '5.05',
          'shear stud': '5.06',
          'bondek': '5.07',
          'edgeform': '5.08',
          'temporary steel': '5.09',
          'bearing pad': '5.10',
        };
        for (final entry in scopeNames.entries) {
          if (n.contains(entry.key)) {
            code = entry.value;
            break;
          }
        }
      }
      if (code == null && section == '3') {
        const siteNames = {
          'lumpsum': '3.02',
          'daywork': '3.03',
          'site measur': '3.04',
          'site survey': '3.05',
          'scanning': '3.06',
          'grouting column': '3.07',
          'underpinning': '3.08',
          'grating': '3.09',
          'handrail': '3.10',
          'hire equipment': '3.11',
          'maeda': '3.12',
          'franna 20': '3.13',
          'franna 30': '3.14',
          'mobile crane 40': '3.15',
          'mobile crane 60': '3.16',
          'mobile crane 80': '3.17',
          'specialised crane': '3.18',
          'site labour': '3.19',
          'drilling anchors': '3.20',
          'pull testing': '3.21',
          'pay apps': '3.22',
          'parking': '3.23',
          'temporary steel props': '3.24',
          'travelling': '3.25',
        };
        for (final entry in siteNames.entries) {
          if (n.contains(entry.key)) {
            code = entry.value;
            break;
          }
        }
      }
      if (code != null) {
        final values = manual.putIfAbsent(code, () => [0, 0, rate]);
        values[0] += qty;
        values[1] += cost;
      } else if (qty != 0 || cost != 0) {
        other
            .putIfAbsent(section, () => [])
            .add(TenderLine(id, name, 'Each', qty, rate, cost));
      }
    }

    for (final row in additional) {
      final calculated = AdditionalItemCalculator.calculate(inputs: row.inputs);
      final category = row.inputs['categoryNumber'];
      final section = category == '1'
          ? '1'
          : category == '2'
          ? '2'
          : category == '4'
          ? '3'
          : category == '5'
          ? '4'
          : '5';
      source(
        row.inputs['name'] ?? 'Additional item',
        calculated.qty ?? 0,
        calculated.rate ?? 0,
        calculated.cost ?? 0,
        section,
        'AI ${row.inputs['code'] ?? ''}',
      );
    }
    for (final row in extra) {
      final calculated = ExtraCostCalculator.calculate(inputs: row.inputs);
      source(
        row.inputs[ExtraCostRow.itemName] ?? 'Extra cost',
        calculated.quantity ?? 0,
        calculated.netRate ?? 0,
        calculated.totalCost ?? 0,
        (row.inputs[ExtraCostRow.category] ?? '').toLowerCase().contains(
                  'hrs',
                ) ||
                (row.inputs[ExtraCostRow.category] ?? '')
                    .toLowerCase()
                    .contains('transport')
            ? '2'
            : '5',
        'EC ${row.inputs[ExtraCostRow.serial] ?? ''}',
      );
    }

    TenderLine auto(String code, String name, String unit) {
      final entered = manual[code];
      if (entered != null) {
        return TenderLine(
          code,
          name,
          unit,
          entered[0],
          entered[0] == 0 ? entered[2] : entered[1] / entered[0],
          entered[1],
        );
      }
      final qty = quantities[code] ?? 0;
      final cost = costs[code] ?? 0;
      return TenderLine(
        code,
        name,
        unit,
        qty,
        code == '2.26'
            ? rates.touchup / 100
            : qty == 0
            ? 0
            : cost / qty,
        cost,
      );
    }

    TenderLine edit(
      String code,
      String name,
      String unit, {
      double qty = 0,
      double rate = 0,
    }) {
      final existing = manual[code];
      final baseQty = existing?[0] ?? qty;
      final baseRate = existing == null
          ? rate
          : baseQty == 0
          ? existing[2]
          : existing[1] / baseQty;
      final q = inputs['$code.qty'] ?? baseQty;
      final r = inputs['$code.rate'] ?? baseRate;
      return TenderLine(code, name, unit, q, r, q * r, editable: true);
    }

    TenderSection section(
      String id,
      String title,
      List<TenderLine> lines,
      double marginPct,
    ) {
      final all = [...lines, ...?other[id]];
      final subtotal = all.fold<double>(0, (sum, line) => sum + line.cost);
      return TenderSection(title, all, subtotal, subtotal * marginPct / 100);
    }

    final prelim = section('1', 'Drafting & Prelims', [
      auto('1.01', 'Indirect costs', 'Ton'),
      edit('1.02', 'As-built survey for drafting', 'Day', rate: 3000),
      edit('1.03', 'Preliminary costs', 'Each'),
    ], 0);
    final hot = section('2', 'Hot Rolled Steel Supply', [
      auto('2.01', 'Structural steel - BHP solid sections', 'Ton'),
      auto('2.02', 'Structural steel - hollow sections', 'Ton'),
      auto('2.03', 'Structural steel - welded beams & columns', 'Ton'),
      auto('2.04', 'Bolts', 'Ton'),
      auto('2.05', 'Fabrication', 'Hrs'),
      auto('2.06', 'Processing', 'Ton'),
      auto('2.07', 'Rolling', 'Each'),
      auto('2.08', 'Zinc primed - 1 coat', 'Ton'),
      auto('2.09', 'Zinc epoxy - 2 coats', 'Ton'),
      auto('2.10', 'Paint - 3 coats', 'Ton'),
      auto('2.11', 'Hot dip galvanising', 'Ton'),
      edit('2.12', 'Transport - normal load', 'Loads', rate: rates.delivery),
      edit(
        '2.13',
        'Transport - to painter / galvanising',
        'Loads',
        rate: rates.painterTransport,
      ),
      edit('2.14', 'Transport - wide load', 'Loads'),
      auto('2.15', 'Waste for BHP solid sections', 'Ton'),
      auto('2.16', 'Waste for WB & WC', 'Ton'),
      auto('2.17', 'Waste for RHS & pipe', 'Ton'),
      auto('2.18', 'Handling', rates.handlingPerTonne ? 'Ton' : 'Each'),
      edit('2.19', 'Bending / pressing', 'Hrs'),
      edit('2.20', 'Machining', 'Hrs'),
      edit(
        '2.21',
        'Precambering / rolling (if not in Step 1)',
        'Ton',
        rate: 2000,
      ),
      edit(
        '2.22',
        'Welding test',
        'Visits',
        qty: tons > 0 ? rates.weldingVisits : 0,
        rate: rates.weldingTest,
      ),
      edit('2.23', 'Welding test - site welds', 'Visits'),
      edit('2.24', 'Galvanising - QA certificate', 'Each'),
      edit('2.25', 'Double dipping surcharge (if not in Step 1)', 'Ton'),
      auto('2.26', 'Touch up (% of coating cost)', 'AUD'),
    ], matrix['overallProfitMargins'] ?? 0);
    final site = section('3', 'Site Installation', [
      edit(
        '3.01',
        'Steel erection & installation',
        'Ton',
        rate: matrix['installationCost'] ?? 0,
      ),
      for (final item in const {
        '3.02': 'Lump sum',
        '3.03': 'Daywork dockets',
        '3.04': 'Site measurement',
        '3.05': 'Site survey - setout',
        '3.06': 'Scanning of concrete',
        '3.07': 'Grouting columns',
        '3.08': 'Grouting underpinning beams',
        '3.09': 'Grating installation',
        '3.10': 'Handrail installation',
        '3.11': 'Hire equipment',
        '3.12': 'Maeda 4T crane',
        '3.13': 'Franna 20T crane',
        '3.14': 'Franna 30T crane',
        '3.15': 'Mobile crane 40T',
        '3.16': 'Mobile crane 60T',
        '3.17': 'Mobile crane 80T',
        '3.18': 'Specialised crane hire',
        '3.19': 'Site labour',
        '3.20': 'Drilling anchors',
        '3.21': 'Anchor pull testing',
        '3.22': 'Pay apps - provisional',
        '3.23': 'Parking fee',
        '3.24': 'Temporary steel props labour',
        '3.25': 'Travel and accommodation',
      }.entries)
        edit(
          item.key,
          item.value,
          const {
                '3.02': 'Lump sum',
                '3.08': 'LM',
                '3.09': 'm²',
                '3.10': 'LM',
                '3.11': 'Weeks',
                '3.12': 'Days',
                '3.13': 'Days',
                '3.14': 'Days',
                '3.15': 'Days',
                '3.16': 'Days',
                '3.17': 'Days',
                '3.18': 'Days',
                '3.19': 'Hrs',
                '3.22': 'Hrs',
                '3.23': 'Days',
                '3.24': 'Hrs',
              }[item.key] ??
              'Each',
        ),
    ], matrix['installationMargins'] ?? 0);
    final cold = section('4', 'Cold Rolled Steel Supply', [
      auto('4.01', 'Purlins, girts, bridging - supply', 'LM'),
      auto('4.02', 'Purlins, girts, bridging - installation', 'LM'),
      edit('4.03', 'Box span or fascia trim sections', 'LM'),
      edit('4.04', 'Custom coil rolled sections', 'LM'),
    ], matrix['overallProfitMargins'] ?? 0);
    final scope = section('5', 'Additional Scope Items', [
      for (final item in const {
        '5.01': 'Chemset anchors',
        '5.02': 'Timber struts 90x45',
        '5.03': 'Grating',
        '5.04': 'Handrail (Monowills)',
        '5.05': 'Turnbuckles',
        '5.06': 'Shear studs',
        '5.07': 'Bondek',
        '5.08': 'Edgeform',
        '5.09': 'Temporary steel',
        '5.10': 'Bearing pads',
      }.entries)
        edit(
          item.key,
          item.value,
          const {
                '5.02': 'M',
                '5.03': 'm²',
                '5.04': 'LM',
                '5.07': 'm²',
                '5.08': 'LM',
              }[item.key] ??
              'Each',
        ),
    ], 10);
    final fabricationRate =
        inputs[offshoreFabricationKey] ??
        (rates.offshoreFabrication > 0 ? rates.offshoreFabrication : null);
    final installationRate =
        inputs[offshoreInstallationKey] ??
        (offshoreInstallationRate > 0 ? offshoreInstallationRate : null);
    final offshoreSiteQuantity = site.lines.first.quantity > 0
        ? site.lines.first.quantity
        : tons;
    return TenderSummary(
      [prelim, hot, site, cold, scope],
      tons,
      purlinTons,
      offshoreFabricationRate: fabricationRate,
      offshoreInstallationRate: installationRate,
      offshoreSectionTotals: [
        prelim.total,
        if (fabricationRate != null)
          tons * fabricationRate
        else if (tons == 0)
          0
        else
          null,
        if (installationRate != null || offshoreSiteQuantity == 0)
          (site.subtotal -
                  site.lines.first.cost +
                  offshoreSiteQuantity * (installationRate ?? 0)) *
              (1 + (matrix['installationMargins'] ?? 0) / 100)
        else
          null,
        cold.total,
        scope.total,
      ],
    );
  }
}
