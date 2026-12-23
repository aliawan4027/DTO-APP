import 'dart:convert';
import 'package:intl/intl.dart';

class ExportTable {
  final String title;
  final List<String> headers;
  final List<List<Object?>> rows;
  final List<double> widths;
  const ExportTable(this.title, this.headers, this.rows, this.widths);
}

class PdfTableRenderer {
  /// Render project-specific tables using the same PDF layout as other exports.
  static String render(String subtitle, List<ExportTable> tables) {
    final pages = <String>[];
    const rowsPerPage = 18;
    for (final table in tables) {
      final rows = table.rows.isEmpty
          ? <List<Object?>>[
              const ['No rows recorded'],
            ]
          : table.rows;
      for (var start = 0; start < rows.length; start += rowsPerPage) {
        final end = (start + rowsPerPage).clamp(0, rows.length);
        pages.add(
          PdfPage(
            table.title,
            subtitle,
            table.headers,
            rows.sublist(start, end),
            table.widths,
          ).content,
        );
      }
    }
    if (pages.isEmpty) throw StateError('No tables to export.');
    return PdfDocument(pages).build();
  }
}

class PdfPage {
  final String content;

  PdfPage(
    String title,
    String subtitle,
    List<String> headers,
    List<List<Object?>> rows,
    List<double> widths,
  ) : content = _draw(title, subtitle, headers, rows, widths);

  static String _draw(
    String title,
    String subtitle,
    List<String> headers,
    List<List<Object?>> rows,
    List<double> widths,
  ) {
    const pageWidth = 842.0;
    const pageHeight = 595.0;
    const margin = 32.0;
    final commands = StringBuffer();
    commands.writeln('0.09 0.23 0.39 rg 0 535 $pageWidth 60 re f');
    _text(commands, margin, 12, 'PRECISE WAY ENGINEERING', 9, '1 1 1');
    _text(commands, margin, 29, title, 17, '1 1 1');
    _text(commands, margin, 49, subtitle, 8, '0.88 0.93 0.98');

    var top = 109.0;
    const headerHeight = 29.0;
    const rowHeight = 22.0;
    var x = margin;
    for (var column = 0; column < headers.length; column++) {
      final width = column < widths.length ? widths[column] : 48.0;
      final bottom = pageHeight - top - headerHeight;
      commands.writeln(
        '0.11 0.46 0.74 rg $x $bottom $width $headerHeight re f',
      );
      _text(
        commands,
        x + 3,
        top + 8,
        _clip(headers[column], width),
        6.2,
        '1 1 1',
      );
      x += width;
    }
    top += headerHeight;

    for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      final row = rows[rowIndex];
      final fill = rowIndex.isEven ? '0.96 0.97 0.98' : '1 1 1';
      x = margin;
      for (var column = 0; column < headers.length; column++) {
        final width = column < widths.length ? widths[column] : 48.0;
        final bottom = pageHeight - top - rowHeight;
        commands.writeln('$fill rg $x $bottom $width $rowHeight re f');
        commands.writeln(
          '0.84 0.87 0.90 RG 0.45 w $x $bottom $width $rowHeight re S',
        );
        final value = column < row.length
            ? _display(row[column], headers[column])
            : '';
        _text(
          commands,
          x + 3,
          top + 7,
          _clip(value, width),
          6.0,
          '0.12 0.16 0.20',
        );
        x += width;
      }
      top += rowHeight;
    }
    commands.writeln('0.87 0.90 0.93 RG 0.6 w 32 34 m 810 34 l S');
    _text(
      commands,
      32,
      569,
      'Generated from saved project calculator data',
      7,
      '0.39 0.45 0.52',
    );
    return commands.toString();
  }

  static void _text(
    StringBuffer output,
    double x,
    double top,
    String text,
    double size,
    String color,
  ) {
    final y = 595 - top - size;
    output.writeln(
      '$color rg BT /F1 $size Tf 1 0 0 1 $x $y Tm (${_escape(text)}) Tj ET',
    );
  }

  static String _display(Object? value, String header) {
    if (value == null || value == '') return '';
    if (value is num) {
      if (header.toLowerCase().contains('cost') ||
          header.toLowerCase().contains('rate') ||
          header.toLowerCase().contains('total')) {
        return NumberFormat.currency(
          locale: 'en_AU',
          name: 'AUD',
          decimalDigits: 0,
        ).format(value.ceil());
      }
      return NumberFormat('#,##0.###').format(value);
    }
    return value.toString();
  }

  static String _clip(String value, double width) {
    final ascii = value.replaceAll(RegExp(r'[^\x20-\x7E]'), '?');
    final limit = (width / 3.4).floor().clamp(3, 45);
    return ascii.length <= limit ? ascii : '${ascii.substring(0, limit - 1)}…';
  }

  static String _escape(String value) => value
      .replaceAll('…', '.')
      .replaceAll('\\', r'\\')
      .replaceAll('(', r'\(')
      .replaceAll(')', r'\)')
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '?');
}

class PdfDocument {
  final List<String> pages;

  const PdfDocument(this.pages);

  String build() {
    final objects = <String>[
      '',
      '<< /Type /Catalog /Pages 2 0 R >>',
      '',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>',
    ];
    final pageRefs = <int>[];
    for (final page in pages) {
      final pageObject = objects.length;
      final contentObject = pageObject + 1;
      pageRefs.add(pageObject);
      final length = utf8.encode(page).length;
      objects.add(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595] '
        '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents $contentObject 0 R >>',
      );
      objects.add('<< /Length $length >>\nstream\n$page\nendstream');
    }
    objects[2] =
        '<< /Type /Pages /Kids [${pageRefs.map((id) => '$id 0 R').join(' ')}] '
        '/Count ${pageRefs.length} >>';

    final output = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (var i = 1; i < objects.length; i++) {
      offsets.add(utf8.encode(output.toString()).length);
      output.writeln('$i 0 obj');
      output.writeln(objects[i]);
      output.writeln('endobj');
    }
    final xrefOffset = utf8.encode(output.toString()).length;
    output.writeln('xref');
    output.writeln('0 ${objects.length}');
    output.writeln('0000000000 65535 f ');
    for (var i = 1; i < offsets.length; i++) {
      output.writeln('${offsets[i].toString().padLeft(10, '0')} 00000 n ');
    }
    output.writeln('trailer << /Size ${objects.length} /Root 1 0 R >>');
    output.writeln('startxref');
    output.writeln(xrefOffset);
    output.write('%%EOF');
    return output.toString();
  }
}
