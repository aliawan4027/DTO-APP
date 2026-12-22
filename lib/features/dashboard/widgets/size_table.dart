import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/size_helpers.dart';
import '../../../data/models/project.dart';

/// Fully responsive table that fills 100% of its parent height and width.
/// Never overflows. Headers always single-line (overflow ellipsis).
/// Font sizes scale with available space via LayoutBuilder.
class SizeTable extends StatelessWidget {
  final String title;
  final bool hideTitle;
  final List<String> columns;
  final Map<ProjectSize, List<int>> data;
  final List<int> totals;
  final List<ProjectSize> sizeOrder; // Custom sort order

  const SizeTable({
    super.key,
    required this.title,
    required this.columns,
    required this.data,
    required this.totals,
    this.hideTitle = false,
    this.sizeOrder = ProjectSize.values, // Default to natural order
  });

  factory SizeTable.withCount({
    Key? key,
    required String title,
    required List<MapEntry<ProjectSize, int>> sizeData,
    required int total,
    bool hideTitle = false,
  }) {
    final Map<ProjectSize, List<int>> d = {};
    for (final s in ProjectSize.values) {
      d[s] = [
        sizeData
            .firstWhere((e) => e.key == s, orElse: () => MapEntry(s, 0))
            .value,
      ];
    }
    return SizeTable(
      key: key,
      title: title,
      columns: const ['COUNT'],
      data: d,
      totals: [total],
      hideTitle: hideTitle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, bc) {
        // Available height split: title ~36px, header row, 6 data rows, total row = 9 rows
        const titleH = 36.0;
        final tableH = bc.maxHeight - (hideTitle ? 0 : titleH);
        // 8 rows total (1 header + 6 sizes + 1 total)
        final rowH = (tableH / 8).clamp(20.0, 60.0);
        // Font scales with row height
        final hdrFs = (rowH * 0.32).clamp(8.0, 13.0);
        final cellFs = (rowH * 0.36).clamp(9.0, 14.0);
        final chipFs = (rowH * 0.30).clamp(8.0, 12.0);

        final numCols = 1 + columns.length;
        final Map<int, TableColumnWidth> colWidths = {
          0: const FlexColumnWidth(1.8),
          for (int i = 1; i < numCols; i++) i: const FlexColumnWidth(1),
        };

        // Dark Navy Blue background for tables
        final tableBackgroundColor = isDarkMode
            ? AppColors.darkNavyBlue
            : Colors.white;

        final borderColor = isDarkMode
            ? AppColors.darkBorder
            : AppColors.border;

        final textColor = isDarkMode
            ? AppColors.darkTextPrimary
            : AppColors.textPrimary;

        final secondaryTextColor = isDarkMode
            ? AppColors.darkTextSecondary
            : AppColors.textSecondary;

        return Container(
          decoration: BoxDecoration(
            color: tableBackgroundColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: isDarkMode
                ? []
                : const [
                    BoxShadow(
                      color: Color(0x14101828),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              if (!hideTitle)
                Container(
                  height: titleH,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: borderColor)),
                  ),
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),

              // Table fills remaining height
              Expanded(
                child: Table(
                  border: TableBorder(
                    horizontalInside: BorderSide(
                      color: borderColor.withValues(alpha: 0.5),
                      width: 0.8,
                    ),
                  ),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  columnWidths: colWidths,
                  children: [
                    _headerRow(
                      rowH,
                      hdrFs,
                      isDarkMode,
                      textColor,
                      secondaryTextColor,
                      borderColor,
                    ),
                    ...sizeOrder.map(
                      (s) => _sizeRow(
                        s,
                        rowH,
                        cellFs,
                        chipFs,
                        isDarkMode,
                        textColor,
                      ),
                    ),
                    _totalRow(rowH, cellFs, isDarkMode, textColor, borderColor),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  TableRow _headerRow(
    double rowH,
    double fs,
    bool isDarkMode,
    Color textColor,
    Color secondaryTextColor,
    Color borderColor,
  ) => TableRow(
    decoration: BoxDecoration(
      color: isDarkMode ? AppColors.darkSurface : AppColors.tableHeader,
    ),
    children: [
      _hCell(
        'PROJECT SIZE',
        rowH,
        fs,
        isDarkMode,
        secondaryTextColor,
        left: true,
      ),
      ...columns.map(
        (c) => _hCell(c, rowH, fs, isDarkMode, secondaryTextColor),
      ),
    ],
  );

  TableRow _sizeRow(
    ProjectSize size,
    double rowH,
    double cellFs,
    double chipFs,
    bool isDarkMode,
    Color textColor,
  ) {
    final vals = data[size] ?? List.filled(columns.length, 0);
    return TableRow(
      decoration: BoxDecoration(
        color: SizeHelpers.getRowColor(size, isDarkMode),
      ),
      children: [
        _chipCell(size, rowH, chipFs, isDarkMode),
        ...vals.map((v) => _dCell(v.toString(), rowH, cellFs, textColor)),
      ],
    );
  }

  TableRow _totalRow(
    double rowH,
    double fs,
    bool isDarkMode,
    Color textColor,
    Color borderColor,
  ) => TableRow(
    decoration: BoxDecoration(
      color: isDarkMode
          ? AppColors.darkSurface.withValues(alpha: 0.5)
          : AppColors.tableTotalRow,
    ),
    children: [
      SizedBox(
        height: rowH,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'TOTAL',
              style: TextStyle(
                fontSize: fs,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
      ...totals.map(
        (v) => SizedBox(
          height: rowH,
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                v.toString(),
                style: TextStyle(
                  fontSize: fs,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _hCell(
    String text,
    double rowH,
    double fs,
    bool isDarkMode,
    Color secondaryTextColor, {
    bool left = false,
  }) => SizedBox(
    height: rowH,
    child: Align(
      alignment: left ? Alignment.centerLeft : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          text,
          textAlign: left ? TextAlign.left : TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: fs,
            fontWeight: FontWeight.w700,
            color: secondaryTextColor,
            letterSpacing: 0.2,
          ),
        ),
      ),
    ),
  );

  Widget _chipCell(ProjectSize size, double rowH, double fs, bool isDarkMode) =>
      SizedBox(
        height: rowH,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: SizeHelpers.getColor(size),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                size.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: fs,
                  fontWeight: FontWeight.w700,
                  color: SizeHelpers.needsDarkText(size)
                      ? AppColors.textPrimary
                      : Colors.white,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _dCell(String text, double rowH, double fs, Color textColor) =>
      SizedBox(
        height: rowH,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              text,
              style: TextStyle(fontSize: fs, color: textColor),
            ),
          ),
        ),
      );
}
