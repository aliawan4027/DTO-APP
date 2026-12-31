import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/additional_item/cost_category.dart';
import '../../../../domain/additional_item/cost_item.dart';
import 'cost_item_row.dart';
import 'add_cost_item_dialog.dart';

class CostCategoryCard extends ConsumerStatefulWidget {
  final CostCategory category;
  final bool allowRateEditing;
  final bool compactTable;
  final Function(CostCategory) onCategoryUpdated;
  final VoidCallback? onLocalContentChanged;
  final Function(CostItem) onItemDeleted;

  const CostCategoryCard({
    super.key,
    required this.category,
    this.allowRateEditing = false,
    this.compactTable = false,
    required this.onCategoryUpdated,
    this.onLocalContentChanged,
    required this.onItemDeleted,
  });

  @override
  ConsumerState<CostCategoryCard> createState() => _CostCategoryCardState();
}

class _CostCategoryCardState extends ConsumerState<CostCategoryCard> {
  late List<CostItem> items;

  @override
  void initState() {
    super.initState();
    items = [...widget.category.items];
  }

  @override
  void didUpdateWidget(CostCategoryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category.id != widget.category.id ||
        !identical(oldWidget.category.items, widget.category.items)) {
      items = [...widget.category.items];
    }
  }

  void _updateItemQuantity(int index, double quantity) {
    print(
      '[CostCategoryCard] Update qty: index=$index, qty=$quantity, item=${items[index].code}',
    );
    setState(() {
      items[index] = items[index].copyWith(quantity: quantity);
    });
    _notifyUpdate();
    widget.onLocalContentChanged?.call();
  }

  void _updateItemRate(int index, double rate) {
    print(
      '[CostCategoryCard] Update rate: index=$index, rate=$rate, item=${items[index].code}',
    );
    setState(() {
      items[index] = items[index].copyWith(rate: rate);
    });
    _notifyUpdate();
  }

  void _deleteItem(int index) {
    final item = items[index];
    setState(() {
      items.removeAt(index);
    });
    widget.onItemDeleted(item);
    _notifyUpdate();
    widget.onLocalContentChanged?.call();
  }

  void _addCustomItem(String itemName) {
    var nextItemNumber = 1;
    for (final item in items) {
      final itemNumber = int.tryParse(item.code.split('.').last) ?? 0;
      if (itemNumber >= nextItemNumber) nextItemNumber = itemNumber + 1;
    }
    final newCode =
        '${widget.category.categoryNumber}.${nextItemNumber.toString().padLeft(2, '0')}';
    final newItem = CostItem(
      id: '${widget.category.id}_${DateTime.now().millisecondsSinceEpoch}',
      code: newCode,
      name: itemName,
      rate: 0, // Will be set later or by user
      quantity: 0,
      isUserDefined: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    setState(() {
      items.add(newItem);
    });
    _notifyUpdate();
    widget.onLocalContentChanged?.call();
  }

  void _notifyUpdate() {
    final updatedCategory = widget.category.copyWith(items: items);
    print(
      '[CostCategoryCard] Category updated: ${widget.category.id}, items=${items.length}, total=${updatedCategory.subtotal}',
    );
    widget.onCategoryUpdated(updatedCategory);
  }

  bool get _hasUserDefinedItems => items.any((item) => item.isUserDefined);

  Color _getCategoryColor() {
    switch (widget.category.categoryNumber) {
      case 1:
        return const Color(0xFFEF4444); // Red
      case 2:
        return const Color(0xFF3B82F6); // Blue
      case 3:
        return const Color(0xFFF97316); // Orange
      case 4:
        return const Color(0xFF22C55E); // Green
      case 5:
        return const Color(0xFFA855F7); // Purple
      default:
        return AppColors.primaryBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryColor = _getCategoryColor();
    final isUserDefined = _hasUserDefinedItems;
    final compactHeader =
        widget.compactTable &&
        (widget.category.categoryNumber == 1 ||
            widget.category.categoryNumber == 2);
    final double categoryTotal = items.fold(0, (sum, item) => sum + item.cost);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Header with Add Button
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compactHeader
                  ? 8
                  : widget.compactTable
                  ? 10
                  : AppTheme.spacing16,
              vertical: compactHeader
                  ? 2
                  : widget.compactTable
                  ? 4
                  : AppTheme.spacing12,
            ),
            decoration: BoxDecoration(
              color: categoryColor,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppTheme.radiusCard),
                topRight: Radius.circular(AppTheme.radiusCard),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.category.categoryName,
                    style: TextStyle(
                      fontSize: compactHeader
                          ? 12
                          : widget.compactTable
                          ? 13
                          : 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => AddCostItemDialog(
                          categoryNumber: widget.category.categoryNumber,
                          onItemAdded: _addCustomItem,
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: EdgeInsets.all(
                        compactHeader
                            ? 2
                            : widget.compactTable
                            ? 3
                            : 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.add,
                        color: Colors.white,
                        size: compactHeader
                            ? 16
                            : widget.compactTable
                            ? 18
                            : 24,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Items Table
          Padding(
            padding: EdgeInsets.all(
              widget.compactTable ? 6 : AppTheme.spacing12,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrowTable = constraints.maxWidth < 600;
                final codeWidth = widget.compactTable
                    ? narrowTable
                          ? 34.0
                          : 40.0
                    : 46.0;
                final quantityWidth = widget.compactTable
                    ? narrowTable
                          ? 46.0
                          : 54.0
                    : 66.0;
                final rateWidth = widget.compactTable
                    ? narrowTable
                          ? 58.0
                          : 70.0
                    : 76.0;
                final costWidth = widget.compactTable
                    ? narrowTable
                          ? 68.0
                          : 75.0
                    : 86.0;
                final actionWidth = widget.compactTable ? 26.0 : 36.0;
                final columnGap = widget.compactTable
                    ? narrowTable
                          ? 4.0
                          : 5.0
                    : 8.0;
                final totalHorizontalPadding = widget.compactTable
                    ? 8.0
                    : AppTheme.spacing8 * 2;
                final tableTargetWidth =
                    constraints.maxWidth - totalHorizontalPadding;
                final fixedColumnWidth =
                    codeWidth +
                    quantityWidth +
                    rateWidth +
                    costWidth +
                    columnGap * 4 +
                    (isUserDefined ? actionWidth : 0);
                final itemNameWidth = tableTargetWidth > fixedColumnWidth
                    ? tableTargetWidth - fixedColumnWidth
                    : 48.0;

                return SizedBox(
                  width: tableTargetWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Table Header
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: categoryColor, width: 2),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: codeWidth,
                              child: Text(
                                'Code',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: categoryColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            SizedBox(width: columnGap),
                            SizedBox(
                              width: itemNameWidth,
                              child: Text(
                                'Item Name',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: categoryColor,
                                ),
                              ),
                            ),
                            SizedBox(width: columnGap),
                            SizedBox(
                              width: quantityWidth,
                              child: Text(
                                'Qty',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: categoryColor,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                            SizedBox(width: columnGap),
                            SizedBox(
                              width: rateWidth,
                              child: Text(
                                'Rate (\$)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: categoryColor,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                            SizedBox(width: columnGap),
                            SizedBox(
                              width: costWidth,
                              child: Text(
                                'Cost (\$)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: categoryColor,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                            if (isUserDefined)
                              SizedBox(
                                width: actionWidth,
                                child: Text(
                                  'Action',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: categoryColor,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: widget.compactTable ? 3 : 8),
                      // Items
                      ...items.asMap().entries.map((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        return CostItemRow(
                          key: ValueKey(item.id),
                          item: item,
                          isEditable: widget.allowRateEditing,
                          canDelete: item.isUserDefined,
                          showActionColumn: isUserDefined,
                          compact: widget.compactTable,
                          codeWidth: codeWidth,
                          itemNameWidth: itemNameWidth,
                          quantityWidth: quantityWidth,
                          rateWidth: rateWidth,
                          costWidth: costWidth,
                          actionWidth: actionWidth,
                          columnGap: columnGap,
                          onQuantityChanged: (qty) =>
                              _updateItemQuantity(index, qty),
                          onRateChanged: (rate) => _updateItemRate(index, rate),
                          onDelete: () => _deleteItem(index),
                          categoryColor: categoryColor,
                        );
                      }).toList(),
                      SizedBox(height: widget.compactTable ? 4 : 12),
                      // Total Row (Red)
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.compactTable
                              ? 0
                              : AppTheme.spacing8,
                          vertical: widget.compactTable ? 4 : AppTheme.spacing8,
                        ),
                        child: Row(
                          children: [
                            SizedBox(width: codeWidth),
                            SizedBox(width: columnGap),
                            SizedBox(
                              width: itemNameWidth,
                              child: Text(
                                'TOTAL',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            SizedBox(width: columnGap),
                            SizedBox(width: quantityWidth),
                            SizedBox(width: columnGap),
                            SizedBox(width: rateWidth),
                            SizedBox(width: columnGap),
                            SizedBox(
                              width: costWidth,
                              child: Text(
                                '\$${categoryTotal.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                            if (isUserDefined) SizedBox(width: actionWidth),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
