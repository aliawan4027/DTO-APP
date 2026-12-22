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
  final Function(CostCategory) onCategoryUpdated;
  final VoidCallback? onLocalContentChanged;
  final Function(CostItem) onItemDeleted;

  const CostCategoryCard({
    super.key,
    required this.category,
    this.allowRateEditing = false,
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
    final newCode =
        '${widget.category.categoryNumber}.${items.length.toString().padLeft(2, '0')}';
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
              horizontal: AppTheme.spacing16,
              vertical: AppTheme.spacing12,
            ),
            decoration: BoxDecoration(
              color: categoryColor,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppTheme.radiusCard),
                topRight: Radius.circular(AppTheme.radiusCard),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.category.categoryName,
                    style: TextStyle(
                      fontSize: 16,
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
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(Icons.add, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Items Table
          Padding(
            padding: EdgeInsets.all(AppTheme.spacing12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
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
                          width: 50,
                          child: Text(
                            'Code',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: categoryColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        SizedBox(width: 12),
                        SizedBox(
                          width: 220,
                          child: Text(
                            'Item Name',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: categoryColor,
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        SizedBox(
                          width: 100,
                          child: Text(
                            'Qty',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: categoryColor,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                        SizedBox(width: 12),
                        SizedBox(
                          width: 100,
                          child: Text(
                            'Rate (\$)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: categoryColor,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                        SizedBox(width: 12),
                        SizedBox(
                          width: 120,
                          child: Text(
                            'Cost (\$)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: categoryColor,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                        if (isUserDefined)
                          SizedBox(
                            width: 50,
                            child: Text(
                              'Action',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: categoryColor,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 8),
                  // Items
                  ...items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return CostItemRow(
                      key: ValueKey(item.id),
                      item: item,
                      isEditable: widget.allowRateEditing,
                      canDelete: item.isUserDefined,
                      onQuantityChanged: (qty) =>
                          _updateItemQuantity(index, qty),
                      onRateChanged: (rate) => _updateItemRate(index, rate),
                      onDelete: () => _deleteItem(index),
                      categoryColor: categoryColor,
                    );
                  }).toList(),
                  SizedBox(height: 12),
                  // Total Row (Red)
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: AppTheme.spacing8,
                      vertical: AppTheme.spacing8,
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: 50),
                        SizedBox(width: 12),
                        SizedBox(
                          width: 220,
                          child: Text(
                            'TOTAL',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        SizedBox(width: 100),
                        SizedBox(width: 12),
                        SizedBox(width: 100),
                        SizedBox(width: 12),
                        SizedBox(
                          width: 120,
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
                        if (isUserDefined) SizedBox(width: 50),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
