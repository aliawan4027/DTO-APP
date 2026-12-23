import 'package:intl/intl.dart';

import '../../../data/models/project.dart';
import '../../../domain/steel/tender_summary.dart';
import '../../exports/data/pdf_table_renderer.dart';

/// Landscape PDF with the same two-column arrangement as the summary screen.
class ProjectCostSummaryPdf {
  static const _blue = '0.11 0.46 0.74';
  static const _green = '0.55 0.76 0.29';
  static const _amber = '1 0.76 0.03';
  static const _purple = '0.61 0.15 0.69';
  static const _red = '0.80 0.13 0.15';
  static const _ink = '0.12 0.16 0.20';
  static const _white = '1 1 1';
  static const _muted = '0.39 0.45 0.52';
  static const _line = '0.84 0.88 0.92';

  static String _sectionColor(String title) =>
      title.contains('Hot Rolled') || title.contains('Steel Fabrication')
      ? _blue
      : title.contains('Cold Rolled')
      ? _green
      : title.contains('Drafting') || title.contains('Indirect Costs')
      ? _purple
      : _amber;

  static String _plain(String value) => value
      .replaceAll('²', '2')
      .replaceAll('·', '|')
      .replaceAll('—', '-')
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '?');

  static String _escape(String value) => _plain(
    value,
  ).replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');

  static void _rect(
    StringBuffer out,
    double x,
    double top,
    double w,
    double h,
    String color,
  ) {
    out.writeln('$color rg $x ${595 - top - h} $w $h re f');
  }

  static double _measure(String text, double size) {
    var units = 0.0;
    for (final char in _plain(text).split('')) {
      units += 'ilI.,:;!| '.contains(char)
          ? .28
          : 'MW@%'.contains(char)
          ? .86
          : .54;
    }
    return units * size;
  }

  static void _text(
    StringBuffer out,
    String value,
    double x,
    double top,
    double width,
    double size,
    String color, {
    bool bold = false,
    bool right = false,
  }) {
    final text = _plain(value);
    final measured = _measure(text, size);
    final fitted = measured > width ? size * width / measured : size;
    final left = right ? x + width - _measure(text, fitted) : x;
    out.writeln(
      '$color rg BT /${bold ? 'F2' : 'F1'} $fitted Tf '
      '1 0 0 1 $left ${595 - top - fitted} Tm (${_escape(text)}) Tj ET',
    );
  }

  static List<String> _wrap(String value, double width, double size) {
    final words = _plain(value).split(RegExp(r'\s+'));
    final lines = <String>[];
    var line = '';
    for (final word in words) {
      final next = line.isEmpty ? word : '$line $word';
      if (line.isNotEmpty && _measure(next, size) > width) {
        lines.add(line);
        line = word;
      } else {
        line = next;
      }
    }
    if (line.isNotEmpty) lines.add(line);
    return lines.isEmpty ? [''] : lines;
  }

  static String _format(Object? value, String header) {
    if (value == null) return '-';
    if (value is! num) return value.toString();
    final number = NumberFormat('#,##0.00').format(value);
    final label = header.toLowerCase();
    return label.contains('cost') || label.contains('rate')
        ? '\$$number'
        : number;
  }

  /// Each column flows independently across pages, repeating its section header.
  static List<StringBuffer> _flow(
    List<ExportTable> tables,
    double x,
    double width, {
    required bool overviewFirst,
    String? heading,
  }) {
    final pages = <StringBuffer>[StringBuffer()];
    var top = 76.0;
    if (heading != null) {
      _text(pages.first, heading, x, top, width, 10, _ink, bold: true);
      top += 16;
    }
    const bottom = 559.0;
    for (final (tableIndex, table) in tables.indexed) {
      final overview = overviewFirst && tableIndex == 0;
      final widths = overview
          ? [145.0, 48.0, 35.0, 67.0, 75.0, 70.0, 70.0]
          : width > 300
          ? [32.0, 174.0, 53.0, 35.0, 91.0, 125.0]
          : [27.0, 81.0, 32.0, 28.0, 47.0, 57.0];
      final scale = width / widths.fold<double>(0, (a, b) => a + b);
      final cols = widths.map((w) => w * scale).toList();
      final font = width > 300 ? 8.0 : 7.0;
      var started = false;
      void header(bool continued) {
        final out = pages.last;
        final color = overview ? _blue : _sectionColor(table.title);
        if (overview) {
          _text(
            out,
            'Tender summary${continued ? ' (continued)' : ''}',
            x,
            top,
            width,
            10,
            _ink,
            bold: true,
          );
          top += 16;
        } else {
          _rect(out, x, top, width, 20, color);
          _text(
            out,
            '${table.title}${continued ? ' (continued)' : ''}',
            x + 5,
            top + 5,
            width - 10,
            font + 1,
            color == _amber || color == _green ? _ink : _white,
            bold: true,
          );
          top += 20;
        }
        _rect(out, x, top, width, 17, _blue);
        var left = x;
        for (var i = 0; i < table.headers.length; i++) {
          _text(
            out,
            table.headers[i],
            left + 3,
            top + 4,
            cols[i] - 6,
            font,
            _white,
            bold: true,
            right: i > 1 || (overview && i == 1),
          );
          left += cols[i];
        }
        top += 17;
      }

      for (final (rowIndex, row) in table.rows.indexed) {
        final label = row.isEmpty ? '' : row.first.toString();
        final description = row.length > 1 ? row[1].toString() : '';
        final grand =
            label == 'Total tender sum' || description == 'Section total';
        final subtotal =
            label.startsWith('Total cumulative') || description == 'Sub-total';
        final labelColumn = overview ? 0 : 1;
        final lines = _wrap(
          _format(row[labelColumn], table.headers[labelColumn]),
          cols[labelColumn] - 6,
          font,
        );
        final height = (lines.length * (font + 2) + 6)
            .clamp(17.0, 44.0)
            .toDouble();
        if (!started || top + height + 8 > bottom) {
          if (top + height + 45 > bottom) {
            pages.add(StringBuffer());
            top = 76;
          }
          header(started);
          started = true;
        }
        final out = pages.last;
        final fill = grand
            ? _red
            : subtotal
            ? '0.87 0.92 0.96'
            : rowIndex.isEven
            ? _white
            : '0.95 0.97 0.98';
        _rect(out, x, top, width, height, fill);
        if (overview && !grand && !subtotal) {
          _rect(out, x, top, 2, height, _sectionColor(label));
        }
        _rect(out, x, top + height - .4, width, .4, _line);
        var left = x;
        for (var i = 0; i < table.headers.length; i++) {
          final value = i < row.length ? _format(row[i], table.headers[i]) : '';
          final color = grand ? _white : _ink;
          if (i == labelColumn) {
            for (var n = 0; n < lines.length && n < 4; n++) {
              _text(
                out,
                lines[n],
                left + 3,
                top + 3 + n * (font + 2),
                cols[i] - 6,
                font,
                color,
                bold: grand || subtotal,
              );
            }
          } else {
            final numeric = overview ? i > 0 : i == 2 || i == 4 || i == 5;
            _text(
              out,
              value,
              left + 3,
              top + (height - font) / 2 - 1,
              cols[i] - 6,
              font,
              color,
              bold: grand || subtotal,
              right: numeric,
            );
          }
          left += cols[i];
        }
        top += height;
      }
      top += 9;
    }
    return pages;
  }

  static String render(
    Project project,
    TenderSummary report,
    List<ExportTable> tables,
  ) => PdfDocument(pages(project, report, tables)).build();

  static List<String> pages(
    Project project,
    TenderSummary report,
    List<ExportTable> tables,
  ) {
    if (tables.isEmpty) throw StateError('No summary tables.');
    final left = _flow(
      [
        tables.first,
        for (final name in [
          'Hot Rolled Steel Supply',
          'Additional Scope Items',
        ])
          ...tables.skip(1).where((table) => table.title == name),
      ],
      24,
      510,
      overviewFirst: true,
    );
    final right = _flow(
      [
        for (final table in tables.skip(1))
          if (table.title != 'Hot Rolled Steel Supply' &&
              table.title != 'Additional Scope Items')
            table,
      ],
      546,
      272,
      overviewFirst: false,
      heading: 'Tender sections',
    );
    final count = left.length > right.length ? left.length : right.length;
    final money = NumberFormat('#,##0.00');
    final pages = <String>[];
    for (var i = 0; i < count; i++) {
      final out = StringBuffer();
      _text(out, 'Project Cost Summary', 24, 15, 600, 18, _ink, bold: true);
      _rect(out, 24, 40, 794, 27, '0.91 0.94 0.97');
      _text(
        out,
        '${project.id} | ${project.name} | Rev ${project.revisionLetter}',
        31,
        48,
        290,
        9,
        _ink,
        bold: true,
      );
      _text(out, project.status.displayName, 325, 48, 76, 8, _muted);
      _rect(out, 405, 43, 165, 21, _red);
      _text(
        out,
        'Tender total \$${money.format(report.total)}',
        411,
        49,
        153,
        8,
        _white,
        bold: true,
      );
      _text(
        out,
        'Hot rolled ${money.format(report.steelTons)} T',
        580,
        48,
        110,
        8,
        _ink,
      );
      _text(
        out,
        'Cold rolled ${money.format(report.purlinTons)} T',
        697,
        48,
        115,
        8,
        _ink,
      );
      if (i < left.length) out.write(left[i]);
      if (i < right.length) out.write(right[i]);
      _rect(out, 24, 568, 794, .5, _line);
      _text(
        out,
        report.hasIncompleteOffshoreRates
            ? 'AUD excluding GST | Offshore totals include priced sections only'
            : 'AUD excluding GST',
        24,
        574,
        500,
        7,
        _muted,
      );
      _text(
        out,
        'Page ${i + 1} of $count',
        718,
        574,
        100,
        7,
        _muted,
        right: true,
      );
      pages.add(out.toString());
    }
    return pages;
  }
}
