import 'pdf_table_renderer.dart';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import 'export_report_data.dart';
import '../../../domain/steel/tender_summary.dart';
import '../../project_cost_summary/data/project_cost_summary_export.dart';
import '../../project_cost_summary/data/project_cost_summary_pdf.dart';

class ProjectExportWriter {
  static TenderSummary _summary(ExportProjectData data) =>
      data.tenderSummary ??
      (throw StateError(
        'Project Cost Summary unavailable for ${data.project.id}.',
      ));

  static const _steelHeaders = [
    'Building',
    'Member ID',
    'Drawing',
    'Revision',
    'Steel Section',
    'Treatment',
    'Qty',
    'Unit Length (m)',
    'Mass (t)',
    'Mass Incl W (t)',
    'Material Cost',
    'Processing Cost',
    'Fabrication Cost',
    'Surface Coating',
    'Indirect Cost',
    'Delivery',
    'Line Total',
  ];
  static const _purlinHeaders = [
    'Building',
    'Serial',
    'Drawing',
    'Revision',
    'Location',
    'Part No.',
    'Section',
    'Spacing (m)',
    'Span (m)',
    'Length (m)',
    'Qty',
    'Total LM',
    'Wastage LM',
    'Supply Rate / LM',
    'Supply Cost',
    'Install Rate / LM',
    'Install Cost',
    'Total Cost',
  ];
  static const _additionalHeaders = [
    'Building',
    'Category',
    'Code',
    'Item',
    'Quantity',
    'Rate',
    'Cost',
  ];
  static const _extraHeaders = [
    'Building',
    'Category',
    'Serial',
    'Item',
    'UOM',
    'Quantity',
    'Rate',
    'Markup',
    'Net Rate',
    'Cost',
  ];

  static List<int> excelBytes(
    ExportReportData report, {
    Set<ExportSection> sections = const {
      ExportSection.overview,
      ExportSection.projectCostSummary,
      ExportSection.projectTonnage,
      ExportSection.purlins,
      ExportSection.additionalItems,
      ExportSection.extraCosts,
    },
  }) {
    if (sections.isEmpty) {
      throw StateError('Select at least one section to export.');
    }
    final excel = Excel.createExcel();
    final firstSheet = _sheetName(
      ExportSection.values.firstWhere(sections.contains),
    );
    excel.rename('Sheet1', firstSheet);
    for (final section in ExportSection.values) {
      if (!sections.contains(section)) continue;
      switch (section) {
        case ExportSection.overview:
          _writeOverviewSheet(excel, report, sections);
          break;
        case ExportSection.projectCostSummary:
          _writeSheet(
            excel,
            'Project Cost Summary',
            'Project Cost Summary',
            _scopeSubtitle(report),
            ProjectCostSummaryExport.exportHeaders,
            [
              for (final data in report.projects)
                ...ProjectCostSummaryExport.exportRows(
                  data.project,
                  _summary(data),
                ),
            ],
            preservePrecision: true,
          );
          break;
        case ExportSection.projectTonnage:
          _writeDetailSheet(
            excel,
            'Project Tonnage',
            'Steel Tonnage',
            _steelHeaders,
            report,
            (data) => data.steelRows,
          );
          break;
        case ExportSection.purlins:
          _writeDetailSheet(
            excel,
            'Purlins',
            'Purlins',
            _purlinHeaders,
            report,
            (data) => data.purlinRows,
          );
          break;
        case ExportSection.additionalItems:
          _writeDetailSheet(
            excel,
            'Additional Items',
            'Additional Items',
            _additionalHeaders,
            report,
            (data) => data.additionalItemRows,
          );
          break;
        case ExportSection.extraCosts:
          _writeDetailSheet(
            excel,
            'Extra Costs',
            'Extra Costs',
            _extraHeaders,
            report,
            (data) => data.extraCostRows,
          );
          break;
      }
    }
    final bytes = excel.encode();
    if (bytes == null) throw StateError('Could not create the Excel workbook.');
    return bytes;
  }

  static String _sheetName(ExportSection section) => switch (section) {
    ExportSection.overview => 'Overview',
    ExportSection.projectCostSummary => 'Project Cost Summary',
    ExportSection.projectTonnage => 'Project Tonnage',
    ExportSection.purlins => 'Purlins',
    ExportSection.additionalItems => 'Additional Items',
    ExportSection.extraCosts => 'Extra Costs',
  };

  static void _writeOverviewSheet(
    Excel excel,
    ExportReportData report,
    Set<ExportSection> sections,
  ) {
    final headers = <String>['Project ID', 'Project Name'];
    if (sections.contains(ExportSection.projectTonnage)) {
      headers.addAll(['Steel Mass Incl W (t)', 'Project Tonnage Cost']);
    }
    if (sections.contains(ExportSection.purlins)) headers.add('Purlins Cost');
    if (sections.contains(ExportSection.additionalItems)) {
      headers.add('Additional Items Cost');
    }
    if (sections.contains(ExportSection.extraCosts)) {
      headers.add('Extra Costs');
    }
    headers.add('Project Total');

    final rows = <List<Object?>>[];
    for (final data in report.projects) {
      final row = <Object?>[data.project.id, data.project.name];
      if (sections.contains(ExportSection.projectTonnage)) {
        row.addAll([data.steelMassIncludingW, data.steelTotal]);
      }
      if (sections.contains(ExportSection.purlins)) row.add(data.purlinTotal);
      if (sections.contains(ExportSection.additionalItems)) {
        row.add(data.additionalItemsTotal);
      }
      if (sections.contains(ExportSection.extraCosts)) {
        row.add(data.extraCostsTotal);
      }
      row.add(_selectedTotal(data, sections));
      rows.add(row);
    }
    _writeSheet(
      excel,
      'Overview',
      'Project Cost Overview',
      _scopeSubtitle(report),
      headers,
      rows,
    );
  }

  static double _selectedTotal(
    ExportProjectData data,
    Set<ExportSection> sections,
  ) =>
      (sections.contains(ExportSection.projectTonnage) ? data.steelTotal : 0) +
      (sections.contains(ExportSection.purlins) ? data.purlinTotal : 0) +
      (sections.contains(ExportSection.additionalItems)
          ? data.additionalItemsTotal
          : 0) +
      (sections.contains(ExportSection.extraCosts) ? data.extraCostsTotal : 0);

  static void _writeDetailSheet(
    Excel excel,
    String sheetName,
    String title,
    List<String> detailHeaders,
    ExportReportData report,
    List<List<Object?>> Function(ExportProjectData) getRows,
  ) {
    final rows = <List<Object?>>[];
    for (final data in report.projects) {
      for (final detail in getRows(data)) {
        rows.add([data.project.id, data.project.name, ...detail]);
      }
      final total = switch (sheetName) {
        'Project Tonnage' => data.steelTotal,
        'Purlins' => data.purlinTotal,
        'Additional Items' => data.additionalItemsTotal,
        _ => data.extraCostsTotal,
      };
      final footer = List<Object?>.filled(detailHeaders.length + 2, null);
      footer[2] = 'SUBTOTAL';
      footer[footer.length - 1] = total;
      rows.add(footer);
      rows.add(List<Object?>.filled(detailHeaders.length + 2, null));
    }
    _writeSheet(excel, sheetName, title, _scopeSubtitle(report), [
      'Project ID',
      'Project Name',
      ...detailHeaders,
    ], rows);
  }

  static void _writeSheet(
    Excel excel,
    String sheetName,
    String title,
    String subtitle,
    List<String> headers,
    List<List<Object?>> rows, {
    bool preservePrecision = false,
  }) {
    final sheet = excel[sheetName];
    final titleStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#173B63'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      bold: true,
      fontSize: 16,
    );
    final subtitleStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#EAF2F8'),
      fontColorHex: ExcelColor.fromHexString('#425466'),
      italic: true,
      fontSize: 10,
    );
    final headerStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#1C75BC'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );
    final totalStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#DCEAF7'),
      bold: true,
    );

    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: headers.length - 1, rowIndex: 0),
    );
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
      ..value = TextCellValue(title)
      ..cellStyle = titleStyle;
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1),
      CellIndex.indexByColumnRow(columnIndex: headers.length - 1, rowIndex: 1),
    );
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1))
      ..value = TextCellValue(subtitle)
      ..cellStyle = subtitleStyle;

    for (var column = 0; column < headers.length; column++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 3),
      );
      cell.value = TextCellValue(headers[column]);
      cell.cellStyle = headerStyle;
      sheet.setColumnWidth(column, _widthFor(headers[column]));
    }
    for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      final row = rows[rowIndex];
      final isSubtotal = row.length > 2 && row[2] == 'SUBTOTAL';
      for (var column = 0; column < headers.length; column++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(
            columnIndex: column,
            rowIndex: rowIndex + 4,
          ),
        );
        final value = column < row.length ? row[column] : null;
        final outputValue =
            !preservePrecision && value is num && _isCurrency(headers[column])
            ? value.ceil()
            : value;
        cell.value = _cellValue(outputValue);
        if (isSubtotal) {
          cell.cellStyle = totalStyle.copyWith(
            numberFormat: NumFormat.custom(
              formatCode: _isCurrency(headers[column])
                  ? (preservePrecision ? r'"AUD " #,##0.00' : r'"AUD " #,##0')
                  : '#,##0.###',
            ),
          );
        } else if (value is num) {
          cell.cellStyle = CellStyle(
            numberFormat: NumFormat.custom(
              formatCode: _isCurrency(headers[column])
                  ? (preservePrecision ? r'"AUD " #,##0.00' : r'"AUD " #,##0')
                  : '#,##0.###',
            ),
          );
        }
      }
    }
    sheet.setRowHeight(0, 28);
    sheet.setRowHeight(1, 20);
    sheet.setRowHeight(3, 30);
  }

  static CellValue _cellValue(Object? value) {
    if (value is int) return IntCellValue(value);
    if (value is num) return DoubleCellValue(value.toDouble());
    return TextCellValue(value?.toString() ?? '');
  }

  static double _widthFor(String header) {
    if (header == 'Project Name' ||
        header == 'Steel Section' ||
        header == 'Item') {
      return 30;
    }
    if (header == 'Drawing' || header == 'Location') return 18;
    if (header.contains('Cost') || header.contains('Rate')) return 18;
    return header.length > 15 ? 19 : 14;
  }

  static bool _isCurrency(String header) {
    final normalized = header.toLowerCase();
    return normalized.contains('cost') ||
        normalized.contains('rate') ||
        normalized == 'project total' ||
        normalized == 'total';
  }

  static String pdfText(
    ExportReportData report, {
    Set<ExportSection> sections = const {
      ExportSection.overview,
      ExportSection.projectCostSummary,
      ExportSection.projectTonnage,
      ExportSection.purlins,
      ExportSection.additionalItems,
      ExportSection.extraCosts,
    },
  }) {
    if (sections.isEmpty) {
      throw StateError('Select at least one section to export.');
    }
    final pages = <String>[];
    if (sections.contains(ExportSection.overview)) {
      pages.add(_overviewPage(report, sections));
    }
    if (sections.contains(ExportSection.projectCostSummary)) {
      for (final data in report.projects) {
        final summary = _summary(data);
        pages.addAll(
          ProjectCostSummaryPdf.pages(
            data.project,
            summary,
            ProjectCostSummaryExport.summaryTables(summary),
          ),
        );
      }
    }
    if (sections.contains(ExportSection.projectTonnage)) {
      pages.addAll(
        _sectionPages(
          report,
          'Project Tonnage',
          _steelHeaders,
          (d) => d.steelRows,
        ),
      );
    }
    if (sections.contains(ExportSection.purlins)) {
      pages.addAll(
        _sectionPages(report, 'Purlins', _purlinHeaders, (d) => d.purlinRows),
      );
    }
    if (sections.contains(ExportSection.additionalItems)) {
      pages.addAll(
        _sectionPages(
          report,
          'Additional Items',
          _additionalHeaders,
          (d) => d.additionalItemRows,
        ),
      );
    }
    if (sections.contains(ExportSection.extraCosts)) {
      pages.addAll(
        _sectionPages(
          report,
          'Extra Costs',
          _extraHeaders,
          (d) => d.extraCostRows,
        ),
      );
    }
    return PdfDocument(pages).build();
  }

  static String _overviewPage(
    ExportReportData report,
    Set<ExportSection> sections,
  ) {
    final headers = <String>['Project ID', 'Project Name'];
    if (sections.contains(ExportSection.projectTonnage)) {
      headers.addAll(['Steel Mass + W', 'Project Tonnage']);
    }
    if (sections.contains(ExportSection.purlins)) headers.add('Purlins');
    if (sections.contains(ExportSection.additionalItems)) {
      headers.add('Additional Items');
    }
    if (sections.contains(ExportSection.extraCosts)) headers.add('Extra Costs');
    headers.add('Project Total');
    final widths = List<double>.generate(headers.length, (index) {
      if (index == 0) return 76;
      if (index == 1) return 156;
      return headers[index].length > 15 ? 105 : 88;
    });
    final rows = <List<Object?>>[
      for (final data in report.projects)
        <Object?>[
          data.project.id,
          data.project.name,
          if (sections.contains(ExportSection.projectTonnage)) ...[
            data.steelMassIncludingW,
            data.steelTotal,
          ],
          if (sections.contains(ExportSection.purlins)) data.purlinTotal,
          if (sections.contains(ExportSection.additionalItems))
            data.additionalItemsTotal,
          if (sections.contains(ExportSection.extraCosts)) data.extraCostsTotal,
          _selectedTotal(data, sections),
        ],
    ];
    return PdfPage(
      'Project Cost Overview',
      _scopeSubtitle(report),
      headers,
      rows.isEmpty
          ? const [
              ['No projects found'],
            ]
          : rows,
      widths,
    ).content;
  }

  static List<String> _sectionPages(
    ExportReportData report,
    String title,
    List<String> detailHeaders,
    List<List<Object?>> Function(ExportProjectData) getRows,
  ) {
    final rows = <List<Object?>>[];
    for (final data in report.projects) {
      for (final detail in getRows(data)) {
        rows.add([data.project.id, ...detail]);
      }
    }
    if (rows.isEmpty) rows.add(const ['-', 'No rows recorded']);
    final headers = ['Project ID', ...detailHeaders];
    final widths = _pdfWidths(title, headers.length);
    const rowsPerPage = 18;
    final pages = <String>[];
    for (var start = 0; start < rows.length; start += rowsPerPage) {
      final end = (start + rowsPerPage < rows.length)
          ? start + rowsPerPage
          : rows.length;
      pages.add(
        PdfPage(
          title,
          '${_scopeSubtitle(report)}  |  Rows ${start + 1}-$end of ${rows.length}',
          headers,
          rows.sublist(start, end),
          widths,
        ).content,
      );
    }
    return pages;
  }

  static List<double> _pdfWidths(String title, int count) {
    if (title == 'Project Tonnage') {
      return [
        44,
        32,
        38,
        42,
        22,
        54,
        36,
        24,
        32,
        32,
        38,
        42,
        40,
        42,
        44,
        38,
        36,
        40,
        40,
      ];
    }
    if (title == 'Purlins') {
      return [
        44,
        32,
        26,
        38,
        22,
        40,
        38,
        48,
        26,
        30,
        30,
        28,
        34,
        36,
        40,
        40,
        40,
        40,
        44,
      ];
    }
    if (title == 'Additional Items') return [70, 42, 45, 42, 196, 68, 68, 74];
    if (title == 'Extra Costs') {
      return [70, 48, 68, 35, 190, 42, 55, 55, 48, 58, 68];
    }
    return List<double>.filled(count, 778 / count);
  }

  static String _scopeSubtitle(ExportReportData report) =>
      report.projects.length == 1
      ? '${report.projects.single.project.id} - ${report.projects.single.project.name}  |  Generated ${DateFormat('dd MMM yyyy').format(DateTime.now())}'
      : 'All projects (${report.projects.length})  |  Generated ${DateFormat('dd MMM yyyy').format(DateTime.now())}';
}
