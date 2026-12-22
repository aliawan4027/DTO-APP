import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../domain/steel/steel_row.dart';
import 'row_card.dart';

class CalculatorCard extends ConsumerStatefulWidget {
  final String projectKey;
  final String userId;

  const CalculatorCard({
    super.key,
    required this.projectKey,
    required this.userId,
  });

  @override
  ConsumerState<CalculatorCard> createState() => _CalculatorCardState();
}

class _CalculatorCardState extends ConsumerState<CalculatorCard> {
  final List<SteelRow> _unsavedRows = [];
  int _nextRowIndex = 0;

  @override
  void initState() {
    super.initState();
    _addBlankRow();
  }

  void _addBlankRow() {
    final rowId =
        'unsaved_${DateTime.now().millisecondsSinceEpoch}_$_nextRowIndex';
    _nextRowIndex++;

    final newRow = SteelRow(
      id: rowId,
      entryId: 'unsaved',
      projectKey: widget.projectKey,
      orderIndex: _unsavedRows.length,
      inputs: {},
      version: 0,
      updatedAt: DateTime.now(),
      updatedBy: widget.userId,
    );

    setState(() {
      _unsavedRows.add(newRow);
    });
  }

  Future<void> _saveEntry() async {
    final meaningfulRows = _unsavedRows.where((row) {
      final section = row.inputs[SteelRow.steelSection];
      final qty = row.inputs[SteelRow.qty];
      final unitLength = row.inputs[SteelRow.unitLength];

      return (section?.isNotEmpty ?? false) &&
          (qty?.isNotEmpty ?? false) &&
          (unitLength?.isNotEmpty ?? false);
    }).toList();

    if (meaningfulRows.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No changes to save')));
      }
      return;
    }

    try {
      final repo = ref.read(steelRepositoryProvider);
      await repo.saveEntry(
        projectKey: widget.projectKey,
        rows: meaningfulRows,
        userUid: widget.userId,
      );

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Saved')));
      }

      setState(() {
        _unsavedRows.clear();
        _nextRowIndex = 0;
        _addBlankRow();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Toolbar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Steel Tonnage Calculator',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    SizedBox(height: AppTheme.spacing8),
                    Text(
                      'Enter take-off values below. Calculated fields update automatically.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _addBlankRow,
                      icon: const Icon(Icons.add),
                      label: const Text('Add row'),
                    ),
                    SizedBox(width: AppTheme.spacing16),
                    ElevatedButton.icon(
                      onPressed: _saveEntry,
                      icon: const Icon(Icons.check),
                      label: const Text('Save entry'),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: AppTheme.spacing24),
            // Column header
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing16,
                vertical: AppTheme.spacing8,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      '#',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'MEMBER ID',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'DRG NO.',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'SECTION',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'QTY',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'MASS (T)',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'COST \$',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  SizedBox(
                    width: 100,
                    child: Text(
                      'ACTIONS',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: AppTheme.spacing24),
            // Row cards
            ..._unsavedRows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;
              return Padding(
                padding: EdgeInsets.only(bottom: AppTheme.spacing16),
                child: RowCard(
                  index: index + 1,
                  row: row,
                  projectKey: widget.projectKey,
                  userId: widget.userId,
                  onDelete: () {
                    setState(() {
                      _unsavedRows.removeAt(index);
                    });
                  },
                  onUpdate: (updatedRow) {
                    setState(() {
                      _unsavedRows[index] = updatedRow;
                    });
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
