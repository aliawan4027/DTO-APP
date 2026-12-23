import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pw_tender_application/data/models/project.dart';
import 'package:pw_tender_application/domain/steel/project_summary_calculator.dart';
import 'package:pw_tender_application/domain/steel/tender_summary.dart';
import 'package:pw_tender_application/features/project_cost_summary/data/project_cost_summary_export.dart';

void main() {
  test('PDF and Excel include the summary and calculator items', () {
    final project = Project.fromJson({
      'id': 'PW123-A',
      'name': 'Example',
      'source': '',
      'status': 'open',
      'tenderers': <String>[],
      'category': '',
      'department': '',
      'estimator': '',
      'dueOn': '2026-01-01',
      'assignedOn': '2026-01-01',
      'scope': '',
      'contacts': <String>[],
      'comments': '',
      'state': '',
      'address': '',
      'distanceKm': 0,
      'createdAt': '2026-01-01',
    });
    const report = TenderSummary(
      [
        TenderSection(
          'Drafting & Prelims',
          [TenderLine('1.01', 'Indirect costs', 'Ton', 2, 450, 900)],
          900,
          90,
        ),
      ],
      2,
      0,
    );
    const sources = {
      'Steel': [SummarySourceItem('360 UB 51', 'Ton', 2, 3400)],
      'Purlins': <SummarySourceItem>[],
      'Additional Items': <SummarySourceItem>[],
      'Extra Costs': <SummarySourceItem>[],
    };
    final pdf = ProjectCostSummaryExport.pdfText(project, report, sources);
    expect(pdf, startsWith('%PDF-1.4'));
    expect(pdf, contains('Project Cost Summary'));
    expect(pdf, contains('Indirect costs'));
    expect(pdf, contains(r'$990.00'));
    final offset = int.parse(
      RegExp(r'startxref\s+(\d+)').firstMatch(pdf)!.group(1)!,
    );
    expect(pdf.substring(offset), startsWith('xref'));
    final workbook = Excel.decodeBytes(
      ProjectCostSummaryExport.excelBytes(project, report, sources),
    );
    expect(workbook.tables.keys, contains('Tender Summary'));
    expect(
      workbook.tables.keys.any((key) => key.contains('Steel source items')),
      isTrue,
    );
  });
}
