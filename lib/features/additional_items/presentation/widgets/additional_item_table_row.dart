import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/additional_item/additional_item_row.dart';
import '../../../../domain/additional_item/additional_item_calculator.dart';
import '../../../../domain/additional_item/calculated_additional_item_row.dart';

class AdditionalItemTableRow extends StatefulWidget {
  final AdditionalItemRow row;
  final int index;
  final Function(Map<String, String>) onUpdate;
  final VoidCallback onDelete;

  const AdditionalItemTableRow({
    super.key,
    required this.row,
    required this.index,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<AdditionalItemTableRow> createState() => _AdditionalItemTableRowState();
}

class _AdditionalItemTableRowState extends State<AdditionalItemTableRow> {
  late Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = {
      AdditionalItemRow.groutingCost: TextEditingController(
        text: widget.row.inputs[AdditionalItemRow.groutingCost] ?? '',
      ),
      AdditionalItemRow.hdBoltsCost: TextEditingController(
        text: widget.row.inputs[AdditionalItemRow.hdBoltsCost] ?? '',
      ),
      AdditionalItemRow.chemsetCost: TextEditingController(
        text: widget.row.inputs[AdditionalItemRow.chemsetCost] ?? '',
      ),
      AdditionalItemRow.location: TextEditingController(
        text: widget.row.inputs[AdditionalItemRow.location] ?? '',
      ),
      AdditionalItemRow.partNo: TextEditingController(
        text: widget.row.inputs[AdditionalItemRow.partNo] ?? '',
      ),
      AdditionalItemRow.section: TextEditingController(
        text: widget.row.inputs[AdditionalItemRow.section] ?? '',
      ),
      AdditionalItemRow.qty: TextEditingController(
        text: widget.row.inputs[AdditionalItemRow.qty] ?? '',
      ),
      AdditionalItemRow.rate: TextEditingController(
        text: widget.row.inputs[AdditionalItemRow.rate] ?? '',
      ),
    };

    for (final controller in _controllers.values) {
      controller.addListener(_notifyUpdate);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _notifyUpdate() {
    widget.onUpdate({
      AdditionalItemRow.groutingCost:
          _controllers[AdditionalItemRow.groutingCost]!.text,
      AdditionalItemRow.hdBoltsCost:
          _controllers[AdditionalItemRow.hdBoltsCost]!.text,
      AdditionalItemRow.chemsetCost:
          _controllers[AdditionalItemRow.chemsetCost]!.text,
      AdditionalItemRow.location:
          _controllers[AdditionalItemRow.location]!.text,
      AdditionalItemRow.partNo: _controllers[AdditionalItemRow.partNo]!.text,
      AdditionalItemRow.section: _controllers[AdditionalItemRow.section]!.text,
      AdditionalItemRow.qty: _controllers[AdditionalItemRow.qty]!.text,
      AdditionalItemRow.rate: _controllers[AdditionalItemRow.rate]!.text,
    });
  }

  @override
  Widget build(BuildContext context) {
    final calculated = AdditionalItemCalculator.calculate(
      inputs: widget.row.inputs,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          // Input row with professional styling
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppTheme.spacing12,
              vertical: AppTheme.spacing8,
            ),
            child: Row(
              children: [
                // Index Badge with Building Label
                _buildIndexBadge(),
                SizedBox(width: AppTheme.spacing12),
                // Excel-style table
                Expanded(child: _buildExcelStyleTable(isDark, calculated)),
                // Actions
                _buildActions(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndexBadge() {
    final buildingLabel = widget.row.buildingLabel ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryBlue,
            AppColors.primaryBlue.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Build #',
            style: const TextStyle(
              fontSize: 9,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            buildingLabel,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              'Row ${widget.index + 1}',
              style: const TextStyle(
                fontSize: 8,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExcelStyleTable(
    bool isDark,
    CalculatedAdditionalItemRow calculated,
  ) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: isDark ? const Color(0xFF33404c) : const Color(0xFFe5e7eb),
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusInput),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            _buildTableHeader(isDark),
            // Data row
            _buildDataRow(isDark, calculated),
          ],
        ),
      ),
    );
  }

  Widget _buildTableHeader(bool isDark) {
    final headerStyle = const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );

    // Column headers with widths
    final headers = [
      ('Grouting \$', 110.0),
      ('HD Bolts \$', 110.0),
      ('Chemset \$', 110.0),
      ('Location', 180.0),
      ('Part No.', 180.0),
      ('Section', 150.0),
      ('Qty', 90.0),
      ('Rate \$', 100.0),
      ('Cost \$', 120.0),
    ];

    return Container(
      height: 36,
      decoration: const BoxDecoration(
        color: Color(0xFF1e3a8a), // Dark blue header
        border: Border(bottom: BorderSide(color: Color(0xFF1e40af), width: 2)),
      ),
      child: Row(
        children: headers.map((header) {
          return Container(
            width: header.$2,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(
                  color: const Color(0xFF2563eb).withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
            ),
            child: Text(
              header.$1,
              style: headerStyle,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDataRow(bool isDark, CalculatedAdditionalItemRow calculated) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0f172a) : const Color(0xFFf0f9ff),
      ),
      child: Row(
        children: [
          _buildInputCell(
            _controllers[AdditionalItemRow.groutingCost]!,
            110,
            isNumeric: true,
          ),
          _buildInputCell(
            _controllers[AdditionalItemRow.hdBoltsCost]!,
            110,
            isNumeric: true,
          ),
          _buildInputCell(
            _controllers[AdditionalItemRow.chemsetCost]!,
            110,
            isNumeric: true,
          ),
          _buildInputCell(_controllers[AdditionalItemRow.location]!, 180),
          _buildInputCell(_controllers[AdditionalItemRow.partNo]!, 180),
          _buildInputCell(_controllers[AdditionalItemRow.section]!, 150),
          _buildInputCell(
            _controllers[AdditionalItemRow.qty]!,
            90,
            isNumeric: true,
          ),
          _buildInputCell(
            _controllers[AdditionalItemRow.rate]!,
            100,
            isNumeric: true,
          ),
          _buildCalculatedCell(
            calculated.cost != null
                ? '\$${calculated.cost!.toStringAsFixed(2)}'
                : '—',
            120,
          ),
        ],
      ),
    );
  }

  Widget _buildInputCell(
    TextEditingController controller,
    double width, {
    bool isNumeric = false,
  }) {
    return Container(
      width: width,
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: const Color(0xFFbfdbfe).withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: TextField(
        controller: controller,
        decoration: const InputDecoration(
          border: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF93c5fd)),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFFbfdbfe)),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF3b82f6), width: 2),
          ),
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        ),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        textAlign: TextAlign.center,
        keyboardType: isNumeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        inputFormatters: isNumeric
            ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
            : null,
      ),
    );
  }

  Widget _buildCalculatedCell(String value, double width) {
    return Container(
      width: width,
      height: 42,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: const Color(0xFFbfdbfe).withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Text(
        value,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryBlue,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: EdgeInsets.only(left: AppTheme.spacing8),
      child: IconButton(
        icon: const Icon(Icons.delete, color: AppColors.danger, size: 20),
        onPressed: widget.onDelete,
        tooltip: 'Delete Row',
        style: IconButton.styleFrom(
          backgroundColor: AppColors.danger.withValues(alpha: 0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }
}
