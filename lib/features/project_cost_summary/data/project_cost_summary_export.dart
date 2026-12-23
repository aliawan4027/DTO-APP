import 'package:excel/excel.dart';

import '../../../data/models/project.dart';
import '../../../domain/steel/project_summary_calculator.dart';
import '../../../domain/steel/tender_summary.dart';
import '../../exports/data/pdf_table_renderer.dart';
import 'project_cost_summary_pdf.dart';

class ProjectCostSummaryExport {
  static const exportHeaders = [
    'Project ID',
    'Project Name',
    'Section',
    'Code',
    'Description',
    'Qty',
    'Unit',
    'Local rate',
    'Local cost',
    'Offshore rate',
    'Offshore cost',
  ];

  /// Rows for the consolidated Excel and administrator workbooks.
  static List<List<Object?>> exportRows(Project project, TenderSummary report) {
    final tables = summaryTables(report);
    return [
      for (final row in tables.first.rows)
        [
          project.id,
          project.name,
          'Tender overview',
          '',
          row[0],
          row[1],
          row[2],
          row[3],
          row[4],
          row[5],
          row[6],
        ],
      if (report.hasIncompleteOffshoreRates)
        [
          project.id,
          project.name,
          'Tender overview',
          '',
          'Offshore rates incomplete. Totals include priced sections only.',
          null,
          '',
          null,
          null,
          null,
          null,
        ],
      for (final table in tables.skip(1))
        for (final row in table.rows)
          [
            project.id,
            project.name,
            table.title,
            row[0],
            row[1],
            row[2],
            row[3],
            row[4],
            row[5],
            null,
            null,
          ],
    ];
  }

  static ExportTable overview(TenderSummary report) {
    double? rate(double? cost, double? tons) => cost == null || tons == null
        ? null
        : tons == 0
        ? 0
        : cost / tons;
    double? offshore(int index) => index < report.offshoreSectionTotals.length
        ? report.offshoreSectionTotals[index]
        : null;
    final cumulative = report.sections
        .take(3)
        .fold<double>(0, (v, s) => v + s.total);
    final offshoreValues = [for (var i = 0; i < 3; i++) offshore(i)];
    final offshoreCumulative = report.offshoreTotal == null
        ? null
        : offshoreValues.fold<double>(0, (v, n) => v + (n ?? 0));
    final totalTons = report.steelTons + report.purlinTons;
    return ExportTable(
      'Tender Summary',
      const [
        'Section',
        'Qty',
        'Unit',
        'Local rate',
        'Local cost',
        'Offshore rate',
        'Offshore cost',
      ],
      [
        for (final (index, section) in report.sections.indexed) ...[
          [
            [
              'Indirect Costs',
              'Steel Fabrication & Supply',
              'Site Erection & Installation',
              'Cold Rolled - Supply & Install',
              'Additional Scope Items - Supply & Install',
            ][index],
            index < 3
                ? report.steelTons
                : index == 3
                ? report.purlinTons
                : null,
            index < 4 ? 'Tons' : '',
            rate(
              section.total,
              index < 3
                  ? report.steelTons
                  : index == 3
                  ? report.purlinTons
                  : null,
            ),
            section.total,
            index == 1 && report.offshoreFabricationRate != null
                ? report.offshoreFabricationRate
                : rate(
                    offshore(index),
                    index < 3
                        ? report.steelTons
                        : index == 3
                        ? report.purlinTons
                        : null,
                  ),
            offshore(index),
          ],
          if (index == 2)
            [
              'Total cumulative - hot rolled',
              report.steelTons,
              'Tons',
              rate(cumulative, report.steelTons),
              cumulative,
              rate(offshoreCumulative, report.steelTons),
              offshoreCumulative,
            ],
        ],
        [
          'Total tender sum',
          totalTons,
          'Tons',
          rate(report.total, totalTons),
          report.total,
          rate(report.offshoreTotal, totalTons),
          report.offshoreTotal,
        ],
      ],
      const [245, 75, 55, 100, 110, 100, 113],
    );
  }

  static List<ExportTable> tables(
    TenderSummary report,
    Map<String, List<SummarySourceItem>> sources,
  ) {
    return [
      overview(report),
      for (final section in report.sections)
        ExportTable(
          section.title,
          const ['Code', 'Description', 'Qty', 'Unit', 'Rate', 'Cost'],
          [
            for (final line in section.lines)
              [
                line.code,
                line.description,
                line.quantity,
                line.unit,
                line.code == '2.26'
                    ? '${(line.rate * 100).toStringAsFixed(2)}%'
                    : line.rate,
                line.cost,
              ],
            ['', 'Sub-total', null, '', null, section.subtotal],
            ['', 'Margin', null, '', null, section.margin],
            ['', 'Section total', null, '', null, section.total],
          ],
          const [65, 330, 85, 65, 110, 123],
        ),
      for (final entry in sources.entries)
        ExportTable(
          '${entry.key} source items',
          const ['Item', 'Qty', 'Unit', 'Cost'],
          [
            for (final item in entry.value)
              [item.name, item.quantity, item.unit, item.cost],
          ],
          const [400, 115, 100, 163],
        ),
    ];
  }

  static String pdfText(
    Project project,
    TenderSummary report,
    Map<String, List<SummarySourceItem>> sources,
  ) {
    return ProjectCostSummaryPdf.render(project, report, summaryTables(report));
  }

  /// The overview and section rows shown on the summary page.
  static List<ExportTable> summaryTables(TenderSummary report) {
    final base = tables(report, const {});
    return [
      base.first,
      for (final (index, section) in report.sections.indexed)
        ExportTable(section.title, base[index + 1].headers, [
          ...base[index + 1].rows.take(section.lines.length),
          if (index == 1) ...[
            for (final step in [true, false])
              [
                step ? '2.27' : '2.28',
                step ? 'Sub-total from Step 1' : 'Sub-total associated items',
                null,
                '',
                null,
                section.lines
                    .where((line) {
                      final match = RegExp(r'^2\.(\d+)$').firstMatch(line.code);
                      return (match != null && int.parse(match[1]!) <= 13) ==
                          step;
                    })
                    .fold<double>(0, (sum, line) => sum + line.cost),
              ],
          ] else
            [
              ['1.04', '', '3.26', '4.05', '5.11'][index],
              'Sub-total',
              null,
              '',
              null,
              section.subtotal,
            ],
          if (index > 0) ...[
            [
              ['', '2.29', '3.27', '4.06', '5.12'][index],
              'Margin',
              null,
              '',
              '${(section.subtotal == 0 ? 0 : section.margin / section.subtotal * 100).toStringAsFixed(2)}%',
              section.margin,
            ],
            [
              ['', '2.30', '3.28', '4.07', '5.13'][index],
              'Section total',
              null,
              '',
              null,
              section.total,
            ],
          ],
          if (index < 4)
            [
              ['1.05', '2.31', '3.29', '4.08'][index],
              'Rate per ton',
              index == 3 ? report.purlinTons : report.steelTons,
              'Ton',
              (index == 3 ? report.purlinTons : report.steelTons) == 0
                  ? 0.0
                  : section.total /
                        (index == 3 ? report.purlinTons : report.steelTons),
              null,
            ],
        ], base[index + 1].widths),
    ];
  }

  static List<int> excelBytes(
    Project project,
    TenderSummary report,
    Map<String, List<SummarySourceItem>> sources,
  ) {
    final excel = Excel.createExcel();
    final allTables = tables(report, sources);
    for (final (index, table) in allTables.indexed) {
      final name = index == 0
          ? 'Tender Summary'
          : '$index ${table.title}'.substring(
              0,
              ('$index ${table.title}').length.clamp(0, 31),
            );
      final sheet = excel[name];
      void put(int row, int column, Object? value, {CellStyle? style}) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
        );
        cell.value = value is num
            ? DoubleCellValue(value.toDouble())
            : TextCellValue(value?.toString() ?? '');
        if (style != null) cell.cellStyle = style;
      }

      final header = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#173B63'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
        bold: true,
      );
      final currency = CellStyle(
        numberFormat: NumFormat.custom(formatCode: r'"AUD " #,##0.00'),
      );
      final total = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#DCEAF7'),
        bold: true,
        numberFormat: NumFormat.custom(formatCode: r'"AUD " #,##0.00'),
      );
      put(0, 0, table.title, style: header);
      put(
        1,
        0,
        '${project.id} - ${project.name} | Rev ${project.revisionLetter} | AUD excluding GST',
      );
      if (index == 0 && report.hasIncompleteOffshoreRates) {
        put(
          2,
          0,
          'Offshore rates incomplete. Totals include priced sections only.',
        );
      }
      for (final (column, label) in table.headers.indexed) {
        put(3, column, label, style: header);
        sheet.setColumnWidth(column, table.widths[column] / 5);
      }
      for (final (rowIndex, row) in table.rows.indexed) {
        for (final (column, value) in row.indexed) {
          final label = row.isEmpty ? '' : row.first.toString();
          final heading = table.headers[column].toLowerCase();
          final isTotal = label == 'Total tender sum';
          put(
            rowIndex + 4,
            column,
            value,
            style:
                value is num &&
                    (heading.contains('cost') || heading.contains('rate'))
                ? isTotal
                      ? total
                      : currency
                : null,
          );
        }
      }
    }
    excel.delete('Sheet1');
    final bytes = excel.encode();
    if (bytes == null) throw StateError('Could not generate Excel workbook.');
    return bytes;
  }
}
