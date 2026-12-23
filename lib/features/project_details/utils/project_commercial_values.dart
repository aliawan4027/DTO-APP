import '../../../domain/steel/project_summary_calculator.dart';
import '../../../domain/steel/tender_summary.dart';
import 'formatting_utils.dart';

/// Commercial values displayed in Project Details, sourced from the tender summary.
class ProjectCommercialValues {
  final double hrsTons;
  final double crsTons;
  final double localPrice;
  final double offshorePrice;
  final double ratePerTon;

  const ProjectCommercialValues._({
    required this.hrsTons,
    required this.crsTons,
    required this.localPrice,
    required this.offshorePrice,
    required this.ratePerTon,
  });

  static ProjectCommercialValues? fromSummary(
    ProjectSummary? summary,
    Map<String, double>? inputs,
  ) {
    final tender = summary?.tenderSummary;
    if (tender == null) return null;
    final totalTons = tender.steelTons + tender.purlinTons;
    final hasFabricationInput =
        inputs?.containsKey(TenderSummary.offshoreFabricationKey) ?? false;
    return ProjectCommercialValues._(
      hrsTons: tender.steelTons,
      crsTons: tender.purlinTons,
      localPrice: tender.total,
      offshorePrice: hasFabricationInput ? (tender.offshoreTotal ?? 0) : 0,
      ratePerTon: totalTons > 0 ? tender.total / totalTons : 0,
    );
  }
}

String formatCommercialCurrency(double? value) =>
    value == 0 ? 'AUD 0' : formatCurrency(value);

String formatCommercialTons(double? value) => value == null
    ? '-'
    : '${formatNumber(value) == '-' ? '0' : formatNumber(value)} T';
