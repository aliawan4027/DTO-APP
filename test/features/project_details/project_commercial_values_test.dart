import 'package:flutter_test/flutter_test.dart';
import 'package:pw_tender_application/domain/steel/project_summary_calculator.dart';
import 'package:pw_tender_application/domain/steel/tender_summary.dart';
import 'package:pw_tender_application/features/project_details/utils/project_commercial_values.dart';

ProjectSummary summaryWith(TenderSummary tender) => ProjectSummary(
  tenderSummary: tender,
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

void main() {
  test('commercial values use tender totals and tonnages', () {
    const tender = TenderSummary(
      [TenderSection('Local', [], 900, 100)],
      8,
      2,
      offshoreSectionTotals: [750],
      offshoreFabricationRate: 50,
    );
    final summary = summaryWith(tender);
    final unset = ProjectCommercialValues.fromSummary(summary, null)!;
    expect(unset.hrsTons, 8);
    expect(unset.crsTons, 2);
    expect(unset.localPrice, 1000);
    expect(unset.ratePerTon, 100);
    expect(unset.offshorePrice, 0);
    final entered = ProjectCommercialValues.fromSummary(summary, {
      TenderSummary.offshoreFabricationKey: 50,
    })!;
    expect(entered.offshorePrice, 750);
    expect(formatCommercialTons(2), '2 T');
    expect(formatCommercialCurrency(0), 'AUD 0');
  });

  test('empty tonnage and missing summary are handled', () {
    const tender = TenderSummary([TenderSection('Local', [], 100, 0)], 0, 0);
    expect(
      ProjectCommercialValues.fromSummary(
        summaryWith(tender),
        null,
      )!.ratePerTon,
      0,
    );
    expect(ProjectCommercialValues.fromSummary(null, null), isNull);
  });
}
