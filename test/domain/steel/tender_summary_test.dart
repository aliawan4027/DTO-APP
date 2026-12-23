import 'package:flutter_test/flutter_test.dart';
import 'package:pw_tender_application/domain/additional_item/additional_item_row.dart';
import 'package:pw_tender_application/domain/steel/steel_calculator.dart';
import 'package:pw_tender_application/domain/steel/steel_rates.dart';
import 'package:pw_tender_application/domain/steel/steel_row.dart';
import 'package:pw_tender_application/domain/steel/steel_section.dart';
import 'package:pw_tender_application/domain/steel/tender_summary.dart';

void main() {
  test('Tender summary combines steel and project inputs once', () {
    const rates = SteelRates();
    final steel = SteelCalculator.calculate(
      inputs: {
        SteelRow.qty: '1',
        SteelRow.unitLength: '10',
        SteelRow.treatment: 'g',
      },
      section: const SteelSection(
        designation: 'Test',
        kgPerM: 50,
        areaPerM: 1,
        matType: 'BHP',
        ratePerTonne: 1700,
      ),
      rates: rates,
    );
    final report = TenderSummary.build(
      steel: [steel],
      purlinLM: 10,
      purlinTons: 0.1,
      purlinSupply: 100,
      purlinInstall: 80,
      additional: [
        AdditionalItemRow.create(
          projectKey: 'P',
          entryId: 'E',
          inputs: {
            'categoryNumber': '3',
            'name': 'Chemset Anchors',
            'quantity': '2',
            'rate': '10',
            'cost': '20',
          },
        ),
      ],
      extra: [],
      rates: rates,
      matrix: {'overallProfitMargins': 10, 'installationMargins': 15},
      inputs: {'5.01.qty': 3, '5.01.rate': 20, '3.01.qty': 2, '3.01.rate': 100},
    );
    expect(report.steelTons, closeTo(0.575, 0.00001));
    expect(report.sections[2].subtotal, 200);
    expect(report.sections[2].margin, 30);
    expect(report.sections[3].subtotal, 180);
    expect(report.sections[4].subtotal, 60);
    expect(report.sections[4].total, 66);
    expect(report.offshoreTotal, isNull);
    final offshore = TenderSummary.build(
      steel: [steel],
      purlinLM: 0,
      purlinTons: 0,
      purlinSupply: 0,
      purlinInstall: 0,
      additional: [],
      extra: [],
      rates: rates.copyWith(offshoreFabrication: 900),
      matrix: {'installationMargins': 15},
      inputs: {'3.01.qty': 2, '3.01.rate': 100},
      offshoreInstallationRate: 1200,
    );
    expect(offshore.offshoreSectionTotals[1], closeTo(517.5, 0.00001));
    expect(offshore.offshoreSectionTotals[2], closeTo(2760, 0.00001));
    expect(offshore.offshoreTotal, isNotNull);
    final entered = TenderSummary.build(
      steel: [steel],
      purlinLM: 0,
      purlinTons: 0,
      purlinSupply: 0,
      purlinInstall: 0,
      additional: [],
      extra: [],
      rates: rates,
      matrix: {'installationMargins': 15},
      inputs: {
        TenderSummary.offshoreFabricationKey: 2400,
        TenderSummary.offshoreInstallationKey: 1200,
        '3.01.qty': 2,
        '3.01.rate': 100,
      },
    );
    expect(entered.offshoreSectionTotals[1], closeTo(0.575 * 2400, 0.00001));
    expect(entered.offshoreSectionTotals[2], closeTo(2 * 1200 * 1.15, 0.00001));
    expect(
      entered.offshoreTotal,
      closeTo(
        entered.offshoreSectionTotals.fold<double>(
          0,
          (sum, value) => sum + value!,
        ),
        0.00001,
      ),
    );
    final fabricationOnly = TenderSummary.build(
      steel: [steel],
      purlinLM: 0,
      purlinTons: 0,
      purlinSupply: 0,
      purlinInstall: 0,
      additional: [],
      extra: [],
      rates: rates,
      matrix: const {},
      inputs: {TenderSummary.offshoreFabricationKey: 2400},
    );
    expect(fabricationOnly.hasIncompleteOffshoreRates, isTrue);
    expect(fabricationOnly.offshoreSectionTotals[2], isNull);
    expect(
      fabricationOnly.offshoreTotal,
      closeTo(
        fabricationOnly.offshoreSectionTotals.whereType<double>().fold<double>(
          0,
          (a, b) => a + b,
        ),
        0.00001,
      ),
    );
    expect(
      report.total,
      closeTo(
        report.sections.fold<double>(0, (sum, section) => sum + section.total),
        0.00001,
      ),
    );
  });
}
