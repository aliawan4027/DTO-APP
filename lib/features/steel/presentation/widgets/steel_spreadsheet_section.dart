import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_section.dart';
import '../../../../domain/steel/steel_rates.dart';
import '../../../../domain/steel/steel_calculator.dart';

/// Spreadsheet-style section matching HTML calculator design
class SteelSpreadsheetSection extends ConsumerWidget {
  final String title;
  final Color accentColor;
  final List<SteelRow> rows;
  final List<SteelSection> sections;
  final SteelRates rates;
  final String projectKey;
  final VoidCallback onAddRow;
  final Function(int, SteelRow) onUpdateRow;
  final Function(int) onDeleteRow;
  final String userId;

  const SteelSpreadsheetSection({
    super.key,
    required this.title,
    required this.accentColor,
    required this.rows,
    required this.sections,
    required this.rates,
    required this.projectKey,
    required this.onAddRow,
    required this.onUpdateRow,
    required this.onDeleteRow,
    required this.userId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? const Color(0xFF33404c)
        : const Color(0xFFcfd6dc);
    final surfaceColor = isDark ? const Color(0xFF1b232b) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(
          left: BorderSide(color: accentColor, width: 4),
          top: BorderSide(color: borderColor, width: 1),
          right: BorderSide(color: borderColor, width: 1),
          bottom: BorderSide(color: borderColor, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Padding(
            padding: EdgeInsets.all(AppTheme.spacing16),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Table header
          _buildTableHeader(context, isDark, borderColor),
          // Rows
          ...rows.asMap().entries.map((entry) {
            return _buildMemberRow(
              context,
              entry.key,
              entry.value,
              isDark,
              borderColor,
            );
          }),
          // Add row button
          _buildAddRowButton(context, isDark, borderColor),
          // Subtotal
          _buildSubtotal(context, isDark, borderColor),
        ],
      ),
    );
  }

  Widget _buildTableHeader(
    BuildContext context,
    bool isDark,
    Color borderColor,
  ) {
    final headerColor = AppColors.textSecondary;
    final bgColor = isDark ? const Color(0xFF12181e) : const Color(0xFFF8F9FA);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.spacing16,
        vertical: AppTheme.spacing12,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(color: borderColor, width: 1),
          bottom: BorderSide(color: borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          // # column
          SizedBox(
            width: 40,
            child: Text(
              '#',
              style: TextStyle(
                fontSize: 12.5,
                color: headerColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Member ID / Description
          Expanded(
            flex: 3,
            child: Text(
              'Member ID / Description',
              style: TextStyle(
                fontSize: 12.5,
                color: headerColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Section
          Expanded(
            flex: 2,
            child: Text(
              'Section',
              style: TextStyle(
                fontSize: 12.5,
                color: headerColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Qty
          SizedBox(
            width: 80,
            child: Text(
              'Qty',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                color: headerColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Length (m)
          SizedBox(
            width: 80,
            child: Text(
              'Length (m)',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                color: headerColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Mass (t)
          SizedBox(
            width: 90,
            child: Text(
              'Mass (t)',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                color: headerColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Cost
          SizedBox(
            width: 110,
            child: Text(
              'Cost',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                color: headerColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Actions
          SizedBox(width: 80),
        ],
      ),
    );
  }

  Widget _buildMemberRow(
    BuildContext context,
    int index,
    SteelRow row,
    bool isDark,
    Color borderColor,
  ) {
    final sectionName = row.inputs[SteelRow.steelSection] ?? '';
    final section = sections.cast<SteelSection?>().firstWhere(
      (s) => s?.designation == sectionName,
      orElse: () => null,
    );

    final calculated = SteelCalculator.calculate(
      inputs: row.inputs,
      section: section,
      rates: rates,
    );

    final memberId = row.inputs[SteelRow.memberId] ?? '';
    final qtyStr = row.inputs[SteelRow.qty] ?? '';
    final lengthStr = row.inputs[SteelRow.unitLength] ?? '';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.spacing16,
        vertical: AppTheme.spacing8,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: borderColor.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // # badge
          SizedBox(
            width: 40,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing4,
                vertical: AppTheme.spacing4,
              ),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          // Member ID input
          Expanded(
            flex: 3,
            child: Padding(
              padding: EdgeInsets.only(right: AppTheme.spacing8),
              child: SizedBox(
                height: 36,
                child: TextField(
                  controller: TextEditingController(text: memberId)
                    ..selection = TextSelection.collapsed(
                      offset: memberId.length,
                    ),
                  decoration: InputDecoration(
                    hintText: 'e.g., C1, B2',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppTheme.spacing8,
                      vertical: AppTheme.spacing8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(3),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(3),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(3),
                      borderSide: BorderSide(color: accentColor, width: 2),
                    ),
                  ),
                  style: TextStyle(fontSize: 13),
                  onChanged: (value) {
                    final updated = row.copyWith(
                      inputs: {...row.inputs, SteelRow.memberId: value},
                    );
                    onUpdateRow(index, updated);
                  },
                ),
              ),
            ),
          ),
          // Section dropdown
          Expanded(
            flex: 2,
            child: Padding(
              padding: EdgeInsets.only(right: AppTheme.spacing8),
              child: SizedBox(
                height: 36,
                child: DropdownButtonFormField<String>(
                  initialValue: sectionName.isEmpty ? null : sectionName,
                  decoration: InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppTheme.spacing8,
                      vertical: AppTheme.spacing8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(3),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(3),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                  isExpanded: true,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                  items: sections.map((sec) {
                    return DropdownMenuItem(
                      value: sec.designation,
                      child: Text(
                        sec.designation,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      final updated = row.copyWith(
                        inputs: {...row.inputs, SteelRow.steelSection: value},
                      );
                      onUpdateRow(index, updated);
                    }
                  },
                ),
              ),
            ),
          ),
          // Qty input
          SizedBox(
            width: 80,
            child: Padding(
              padding: EdgeInsets.only(right: AppTheme.spacing8),
              child: SizedBox(
                height: 36,
                child: TextField(
                  controller: TextEditingController(
                    text: qtyStr,
                  )..selection = TextSelection.collapsed(offset: qtyStr.length),
                  decoration: InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppTheme.spacing8,
                      vertical: AppTheme.spacing8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  style: TextStyle(fontSize: 13),
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  onChanged: (value) {
                    final updated = row.copyWith(
                      inputs: {...row.inputs, SteelRow.qty: value},
                    );
                    onUpdateRow(index, updated);
                  },
                ),
              ),
            ),
          ),
          // Length input
          SizedBox(
            width: 80,
            child: Padding(
              padding: EdgeInsets.only(right: AppTheme.spacing8),
              child: SizedBox(
                height: 36,
                child: TextField(
                  controller: TextEditingController(text: lengthStr)
                    ..selection = TextSelection.collapsed(
                      offset: lengthStr.length,
                    ),
                  decoration: InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppTheme.spacing8,
                      vertical: AppTheme.spacing8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  style: TextStyle(fontSize: 13),
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  onChanged: (value) {
                    final updated = row.copyWith(
                      inputs: {...row.inputs, SteelRow.unitLength: value},
                    );
                    onUpdateRow(index, updated);
                  },
                ),
              ),
            ),
          ),
          // Mass (auto-calculated)
          SizedBox(
            width: 90,
            child: Padding(
              padding: EdgeInsets.only(right: AppTheme.spacing8),
              child: Text(
                _formatMass(calculated.massIncW),
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ),
          ),
          // Cost (auto-calculated)
          SizedBox(
            width: 110,
            child: Padding(
              padding: EdgeInsets.only(right: AppTheme.spacing8),
              child: Text(
                _formatCost(calculated.costTotal),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 13,
                  color: accentColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          // Actions
          SizedBox(
            width: 80,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.more_horiz, size: 18),
                  onPressed: () => _showRowMenu(context, index, row),
                  tooltip: 'More options',
                  padding: EdgeInsets.all(4),
                  constraints: BoxConstraints(),
                ),
                SizedBox(width: 4),
                IconButton(
                  icon: Icon(Icons.delete_outline, size: 18),
                  onPressed: () => onDeleteRow(index),
                  tooltip: 'Delete',
                  padding: EdgeInsets.all(4),
                  constraints: BoxConstraints(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRowMenu(BuildContext context, int index, SteelRow row) {
    // Show bottom sheet or dialog with expanded row details
    // For now, just show a placeholder
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Edit detailed fields for row ${index + 1}'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _buildAddRowButton(
    BuildContext context,
    bool isDark,
    Color borderColor,
  ) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacing12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onAddRow,
          icon: Icon(Icons.add, size: 18),
          label: Text('Add Member'),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal: AppTheme.spacing16,
              vertical: AppTheme.spacing12,
            ),
            side: BorderSide(color: borderColor),
          ),
        ),
      ),
    );
  }

  Widget _buildSubtotal(BuildContext context, bool isDark, Color borderColor) {
    // Calculate subtotal
    double totalMass = 0;
    double totalCost = 0;

    for (final row in rows) {
      final sectionName = row.inputs[SteelRow.steelSection] ?? '';
      final section = sections.cast<SteelSection?>().firstWhere(
        (s) => s?.designation == sectionName,
        orElse: () => null,
      );

      final calculated = SteelCalculator.calculate(
        inputs: row.inputs,
        section: section,
        rates: rates,
      );

      final mass = calculated.massIncW;
      final cost = calculated.costTotal;

      if (mass is double) totalMass += mass;
      if (cost is double) totalCost += cost;
    }

    return Container(
      padding: EdgeInsets.all(AppTheme.spacing16),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.05),
        border: Border(top: BorderSide(color: borderColor, width: 2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Subtotal (${rows.length} ${rows.length == 1 ? 'member' : 'members'})',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          Row(
            children: [
              Text(
                '${totalMass.toStringAsFixed(3)} t',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(width: AppTheme.spacing24),
              Text(
                _formatCost(totalCost),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatMass(dynamic value) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    return NumberFormatter.fmt(value);
  }

  String _formatCost(dynamic value) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    if (value is! double && value is! int) return '-';
    final num = value is int ? value.toDouble() : value as double;
    return NumberFormatter.currency(num);
  }
}
