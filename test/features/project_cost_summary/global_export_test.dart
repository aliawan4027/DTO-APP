import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pw_tender_application/data/models/project.dart';
import 'package:pw_tender_application/domain/steel/tender_summary.dart';
import 'package:pw_tender_application/features/exports/data/export_report_data.dart';
import 'package:pw_tender_application/features/exports/data/project_export_writer.dart';

void main() {
  test('Selected project cost summary exports to Excel and PDF', () {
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
    const summary = TenderSummary(
      [
        TenderSection(
          'Drafting & Prelims',
          [TenderLine('1.01', 'Indirect costs', 'Ton', 2, 450, 900)],
          900,
          0,
        ),
        TenderSection('Hot Rolled Steel Supply', [], 0, 0),
        TenderSection('Site Installation', [], 0, 0),
        TenderSection('Cold Rolled Steel Supply', [], 0, 0),
        TenderSection('Additional Scope Items', [], 0, 0),
      ],
      2,
      0,
    );
    final report = ExportReportData([
      ExportProjectData(
        project: project,
        projectKey: 'key',
        steelRows: const [],
        purlinRows: const [],
        additionalItemRows: const [],
        extraCostRows: const [],
        steelMassIncludingW: 2,
        steelTotal: 0,
        purlinTotal: 0,
        additionalItemsTotal: 0,
        extraCostsTotal: 0,
        tenderSummary: summary,
      ),
    ]);
    const sections = {ExportSection.projectCostSummary};
    final workbook = Excel.decodeBytes(
      ProjectExportWriter.excelBytes(report, sections: sections),
    );
    expect(workbook.tables.keys, contains('Project Cost Summary'));
    expect(
      workbook.tables['Project Cost Summary']!.rows
          .expand((row) => row)
          .any((cell) => cell?.value.toString() == 'Indirect costs'),
      isTrue,
    );
    final pdf = ProjectExportWriter.pdfText(report, sections: sections);
    expect(pdf, contains('Project Cost Summary'));
    expect(pdf, contains('Indirect costs'));
    expect(pdf, contains(r'$900.00'));
  });
}
