import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'summary_section_card.dart';

/// A full-width table with a minimum readable width on narrow windows.
class SummaryTable extends StatefulWidget {
  final List<String> headers;
  final List<DataRow> rows;
  final bool groupMarkets;

  const SummaryTable({
    super.key,
    required this.headers,
    required this.rows,
    this.groupMarkets = false,
  });

  @override
  State<SummaryTable> createState() => _SummaryTableState();
}

class _SummaryTableState extends State<SummaryTable> {
  // Expansion tiles also use PageStorage. Keep table offsets out of that bucket.
  final _scrollController = ScrollController(keepScrollOffset: false);

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool _numeric(int index) {
    final label = widget.headers[index].toLowerCase();
    return label.contains('qty') ||
        label.contains('ton') ||
        label.contains('rate') ||
        label.contains('cost');
  }

  String _text(Widget widget) => widget is Text
      ? widget.data ?? ''
      : widget is SizedBox
      ? ''
      : ' ';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final headers = widget.headers;
    if (headers.isEmpty) return const SizedBox.shrink();
    final descriptionIndex = headers.indexOf('Description');
    final flexible = descriptionIndex >= 0 ? descriptionIndex : 0;
    final minimums = [
      for (var i = 0; i < headers.length; i++)
        if (widget.groupMarkets)
          [185.0, 54.0, 48.0, 88.0, 96.0, 100.0, 96.0][i]
        else if (i == flexible)
          155.0
        else if (headers[i].isEmpty)
          40.0
        else if (headers[i] == 'Code' || headers[i] == 'Unit')
          56.0
        else
          75.0,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth = minimums.fold<double>(0, (a, b) => a + b);
        final width = math.max(minWidth, constraints.maxWidth);
        final extra = width - minWidth;
        final widths = [
          for (var i = 0; i < headers.length; i++)
            minimums[i] +
                (i == flexible
                    ? extra * .55
                    : extra * .45 / math.max(1, headers.length - 1)),
        ];
        if (headers.length == 1) widths[0] = width;
        Widget cell(
          Widget child,
          double size, {
          required bool numeric,
          bool divider = false,
        }) => SizedBox(
          width: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: divider
                  ? Border(
                      left: BorderSide(
                        color: colors.outlineVariant.withValues(alpha: .55),
                      ),
                    )
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Align(
                alignment: numeric
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: child,
              ),
            ),
          ),
        );
        final headerStyle = TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
        return SingleChildScrollView(
          controller: _scrollController,
          primary: false,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.groupMarkets && headers.length == 7)
                    Container(
                      height: 24,
                      color: SummaryColors.steel,
                      child: Row(
                        children: [
                          SizedBox(width: widths[0] + widths[1] + widths[2]),
                          cell(
                            Text('Local steel option', style: headerStyle),
                            widths[3] + widths[4],
                            numeric: true,
                          ),
                          cell(
                            Text('Offshore steel option', style: headerStyle),
                            widths[5] + widths[6],
                            numeric: true,
                            divider: true,
                          ),
                        ],
                      ),
                    ),
                  Container(
                    height: 30,
                    color: SummaryColors.steel,
                    child: Row(
                      children: [
                        for (var i = 0; i < headers.length; i++)
                          cell(
                            Text(headers[i], style: headerStyle),
                            widths[i],
                            numeric: _numeric(i),
                            divider: widget.groupMarkets && i == 5,
                          ),
                      ],
                    ),
                  ),
                  for (final row in widget.rows)
                    Builder(
                      builder: (context) {
                        final labels = row.cells
                            .map((c) => _text(c.child))
                            .toList();
                        final grand = labels.contains('Total tender sum');
                        final subtotal = labels.any(
                          (s) =>
                              s == 'Total cumulative - hot rolled' ||
                              s == 'Sub-total' ||
                              s == 'Section total' ||
                              s.startsWith('Sub-total '),
                        );
                        return _SummaryTableRow(
                          grand: grand,
                          subtotal: subtotal,
                          index: widget.rows.indexOf(row),
                          accent:
                              widget.groupMarkets &&
                                  !grand &&
                                  !subtotal &&
                                  labels.isNotEmpty
                              ? SummaryColors.forSection(labels.first)
                              : null,
                          child: Row(
                            children: [
                              for (var i = 0; i < headers.length; i++)
                                cell(
                                  i >= row.cells.length
                                      ? const SizedBox.shrink()
                                      : labels[i].isEmpty &&
                                            headers[i].isNotEmpty
                                      ? Text(
                                          '—',
                                          style: TextStyle(
                                            color: grand
                                                ? colors.onPrimary.withValues(
                                                    alpha: .7,
                                                  )
                                                : colors.onSurfaceVariant
                                                      .withValues(alpha: .55),
                                          ),
                                        )
                                      : row.cells[i].child,
                                  widths[i],
                                  numeric: _numeric(i),
                                  divider: widget.groupMarkets && i == 5,
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SummaryTableRow extends StatefulWidget {
  final bool grand;
  final bool subtotal;
  final int index;
  final Color? accent;
  final Widget child;
  const _SummaryTableRow({
    required this.grand,
    required this.subtotal,
    required this.index,
    this.accent,
    required this.child,
  });

  @override
  State<_SummaryTableRow> createState() => _SummaryTableRowState();
}

class _SummaryTableRowState extends State<_SummaryTableRow> {
  bool hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final background = widget.grand
        ? colors.primary
        : widget.subtotal
        ? Color.alphaBlend(
            colors.primary.withValues(alpha: .10),
            colors.surface,
          )
        : hovering
        ? colors.surfaceContainerHighest.withValues(alpha: .55)
        : widget.index.isEven
        ? colors.surface
        : Color.alphaBlend(
            colors.onSurface.withValues(alpha: .035),
            colors.surface,
          );
    return MouseRegion(
      onEnter: (_) => setState(() => hovering = true),
      onExit: (_) => setState(() => hovering = false),
      child: Container(
        height: 32,
        decoration: BoxDecoration(
          color: widget.grand ? null : background,
          gradient: widget.grand ? SummaryColors.total : null,
          border: widget.grand
              ? null
              : Border(
                  bottom: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: .45),
                    width: .7,
                  ),
                ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: widget.accent == null
                ? null
                : Border(left: BorderSide(color: widget.accent!, width: 3)),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: widget.grand ? Colors.white : colors.onSurface,
              fontSize: 12,
              fontWeight: widget.grand || widget.subtotal
                  ? FontWeight.w600
                  : FontWeight.w400,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
