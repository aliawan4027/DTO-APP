import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/additional_item/cost_item.dart';

class CostItemRow extends StatefulWidget {
  final CostItem item;
  final bool isEditable;
  final bool canDelete;
  final bool showActionColumn;
  final bool compact;
  final double codeWidth;
  final double itemNameWidth;
  final double quantityWidth;
  final double rateWidth;
  final double costWidth;
  final double actionWidth;
  final double columnGap;
  final Function(double) onQuantityChanged;
  final Function(double) onRateChanged;
  final VoidCallback onDelete;
  final Color categoryColor;

  const CostItemRow({
    super.key,
    required this.item,
    required this.isEditable,
    required this.canDelete,
    this.showActionColumn = false,
    this.compact = false,
    required this.codeWidth,
    required this.itemNameWidth,
    required this.quantityWidth,
    required this.rateWidth,
    required this.costWidth,
    required this.actionWidth,
    required this.columnGap,
    required this.onQuantityChanged,
    required this.onRateChanged,
    required this.onDelete,
    required this.categoryColor,
  });

  @override
  State<CostItemRow> createState() => _CostItemRowState();
}

class _CostItemRowState extends State<CostItemRow> {
  late TextEditingController _qtyController;
  late TextEditingController _rateController;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(
      text: widget.item.quantity.toStringAsFixed(2),
    );
    _rateController = TextEditingController(
      text: widget.item.rate.toStringAsFixed(2),
    );
  }

  @override
  void didUpdateWidget(CostItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _qtyController.text = widget.item.quantity.toStringAsFixed(2);
      _rateController.text = widget.item.rate.toStringAsFixed(2);
    } else {
      final displayedQuantity = double.tryParse(_qtyController.text);
      if (displayedQuantity == null ||
          displayedQuantity != widget.item.quantity) {
        _qtyController.text = widget.item.quantity.toStringAsFixed(2);
      }
      final displayedRate = double.tryParse(_rateController.text);
      if (displayedRate == null || displayedRate != widget.item.rate) {
        _rateController.text = widget.item.rate.toStringAsFixed(2);
      }
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  void _handleQuantityChange(String value) {
    final qty = double.tryParse(value) ?? 0;
    print('[CostItemRow] Qty changed: ${widget.item.code} = $qty');
    widget.onQuantityChanged(qty);
  }

  void _handleRateChange(String value) {
    if (widget.isEditable) {
      final rate = double.tryParse(value) ?? 0;
      print('[CostItemRow] Rate changed: ${widget.item.code} = $rate');
      widget.onRateChanged(rate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cost = widget.item.cost;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark
        ? Color.lerp(widget.categoryColor, Colors.white, .4)!
        : widget.categoryColor;
    return Padding(
      padding: EdgeInsets.only(bottom: widget.compact ? 4 : 8),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.compact ? 34 : 40),
        child: Row(
          children: [
            // Code
            SizedBox(
              width: widget.codeWidth,
              child: Text(
                widget.item.code,
                style: TextStyle(
                  fontSize: widget.compact ? 12 : 11,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(width: widget.columnGap),
            // Item Name
            SizedBox(
              width: widget.itemNameWidth,
              child: Text(
                widget.item.name,
                style: TextStyle(
                  fontSize: widget.compact ? 12 : 11,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurface,
                ),
              ),
            ),
            SizedBox(width: widget.columnGap),
            // Quantity Input
            SizedBox(
              width: widget.quantityWidth,
              child: TextField(
                controller: _qtyController,
                enabled: true, // Always editable
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 4 : 8,
                    vertical: widget.compact ? 3 : 4,
                  ),
                  isDense: true,
                  filled: true,
                  fillColor: colors.surfaceContainerHighest,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: colors.onSurface),
                onChanged: _handleQuantityChange,
              ),
            ),
            SizedBox(width: widget.columnGap),
            // Rate Input (editable only if card has user-defined items)
            SizedBox(
              width: widget.rateWidth,
              child: TextField(
                controller: _rateController,
                enabled: widget.isEditable,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 4 : 8,
                    vertical: widget.compact ? 3 : 4,
                  ),
                  isDense: true,
                  filled: true,
                  fillColor: colors.surfaceContainerHighest,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: colors.onSurface),
                onChanged: _handleRateChange,
              ),
            ),
            SizedBox(width: widget.columnGap),
            // Cost (Read-only, Auto-calculated)
            SizedBox(
              width: widget.costWidth,
              child: Text(
                '\$${cost.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
                textAlign: TextAlign.right,
              ),
            ),
            if (widget.showActionColumn)
              SizedBox(
                width: widget.actionWidth,
                child: widget.canDelete
                    ? IconButton(
                        icon: Icon(
                          Icons.delete,
                          size: widget.compact ? 13 : 16,
                          color: AppColors.danger,
                        ),
                        onPressed: widget.onDelete,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      )
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}
