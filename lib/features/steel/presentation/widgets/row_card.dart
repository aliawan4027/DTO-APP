import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_section.dart';
import '../../../../domain/steel/steel_calculator.dart';
import 'calculated_cell.dart';

class RowCard extends ConsumerStatefulWidget {
  final int index;
  final SteelRow row;
  final String projectKey;
  final String userId;
  final VoidCallback onDelete;
  final Function(SteelRow) onUpdate;

  const RowCard({
    super.key,
    required this.index,
    required this.row,
    required this.projectKey,
    required this.userId,
    required this.onDelete,
    required this.onUpdate,
  });

  @override
  ConsumerState<RowCard> createState() => _RowCardState();
}

class _RowCardState extends ConsumerState<RowCard> {
  late Map<String, String> _inputs;
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _inputs = Map.from(widget.row.inputs);
    _expanded = widget.row.entryId == 'unsaved';
  }

  void _updateInput(String key, String value) {
    setState(() {
      _inputs[key] = value;
    });
    widget.onUpdate(widget.row.copyWith(inputs: _inputs));
  }

  String _formatNumber(dynamic value, {int decimals = 2}) {
    if (value == null || value == '-' || value.toString() == 'CHECK')
      return '-';
    return NumberFormatter.fmt(value);
  }

  String _formatCurrency(dynamic value) {
    if (value == null || value == '-' || value.toString() == 'CHECK')
      return '-';
    final num = value is String ? double.tryParse(value) : (value as double?);
    if (num == null) return '-';
    return NumberFormatter.currency(num);
  }

  @override
  Widget build(BuildContext context) {
    final sectionAsync = ref.watch(steelSectionsProvider);
    final ratesAsync = ref.watch(steelRatesProvider(widget.projectKey));

    return sectionAsync.when(
      data: (sections) => ratesAsync.when(
        data: (rates) {
          final memberId = _inputs[SteelRow.memberId] ?? '';
          final drgNo = _inputs[SteelRow.drgNo] ?? '';
          final sectionName = _inputs[SteelRow.steelSection] ?? '';
          final qtyStr = _inputs[SteelRow.qty] ?? '';

          final section = sections.findByDesignation(sectionName);

          final calculated = SteelCalculator.calculate(
            inputs: _inputs,
            section: section,
            rates: rates,
          );

          final qty = double.tryParse(qtyStr) ?? 0;
          final mass = calculated.mass is String
              ? '-'
              : _formatNumber(calculated.mass);
          final costStr = calculated.costTotal is String
              ? '-'
              : _formatCurrency(calculated.costTotal);

          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              side: const BorderSide(color: AppColors.border, width: 1),
            ),
            child: Column(
              children: [
                // Collapsed header
                InkWell(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Padding(
                    padding: EdgeInsets.all(AppTheme.spacing16),
                    child: Row(
                      children: [
                        // Number badge
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusInput,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '${widget.index}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ),
                        SizedBox(width: AppTheme.spacing16),
                        // Member ID
                        Expanded(
                          flex: 1,
                          child: Text(
                            memberId.isEmpty ? '-' : memberId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Drg No
                        Expanded(
                          flex: 1,
                          child: Text(
                            drgNo.isEmpty ? '-' : drgNo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Section
                        Expanded(
                          flex: 2,
                          child: Text(
                            sectionName.isEmpty ? '-' : sectionName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Qty
                        Expanded(
                          flex: 1,
                          child: Text(
                            qty > 0 ? _formatNumber(qty, decimals: 3) : '-',
                            textAlign: TextAlign.right,
                          ),
                        ),
                        // Mass
                        Expanded(
                          flex: 1,
                          child: Text('$mass t', textAlign: TextAlign.right),
                        ),
                        // Cost
                        Expanded(
                          flex: 1,
                          child: Text(
                            costStr,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        // Actions
                        SizedBox(
                          width: 100,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                ),
                                onPressed: widget.onDelete,
                                tooltip: 'Delete',
                              ),
                              IconButton(
                                icon: Icon(
                                  _expanded
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    setState(() => _expanded = !_expanded),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Expanded body
                if (_expanded)
                  Padding(
                    padding: EdgeInsets.all(AppTheme.spacing16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(),
                        SizedBox(height: AppTheme.spacing8),
                        // Input sections
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildInputField(
                                context,
                                SteelRow.memberId,
                                'Member ID',
                                _inputs[SteelRow.memberId] ?? '',
                              ),
                            ),
                            SizedBox(width: AppTheme.spacing12),
                            Expanded(
                              child: _buildInputField(
                                context,
                                SteelRow.steelSection,
                                'Steel Section',
                                _inputs[SteelRow.steelSection] ?? '',
                              ),
                            ),
                            SizedBox(width: AppTheme.spacing12),
                            Expanded(
                              child: _buildInputField(
                                context,
                                SteelRow.qty,
                                'QTY',
                                _inputs[SteelRow.qty] ?? '',
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppTheme.spacing12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildInputField(
                                context,
                                SteelRow.drgNo,
                                'Drg No.',
                                _inputs[SteelRow.drgNo] ?? '',
                              ),
                            ),
                            SizedBox(width: AppTheme.spacing12),
                            Expanded(
                              child: _buildInputField(
                                context,
                                SteelRow.treatment,
                                'Treatment',
                                _inputs[SteelRow.treatment] ?? '',
                              ),
                            ),
                            SizedBox(width: AppTheme.spacing12),
                            Expanded(
                              child: _buildInputField(
                                context,
                                SteelRow.unitLength,
                                'Unit Length (m)',
                                _inputs[SteelRow.unitLength] ?? '',
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppTheme.spacing16),
                        // Calculated section
                        Container(
                          padding: EdgeInsets.all(AppTheme.spacing12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F5F8),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusInput,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CALCULATED FIELDS',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              SizedBox(height: AppTheme.spacing12),
                              GridView.count(
                                crossAxisCount: 4,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: AppTheme.spacing12,
                                crossAxisSpacing: AppTheme.spacing12,
                                childAspectRatio: 1,
                                children: [
                                  CalculatedCell(
                                    label: 'Mat Type',
                                    value: calculated.matType,
                                    hint: calculated.needsHints['Mat Type'],
                                  ),
                                  CalculatedCell(
                                    label: 'λ Length',
                                    value: calculated.sLength,
                                    hint: calculated.needsHints['λ Length'],
                                  ),
                                  CalculatedCell(
                                    label: 'Mass (T)',
                                    value: calculated.mass,
                                    hint: calculated.needsHints['Mass (T)'],
                                  ),
                                  CalculatedCell(
                                    label: 'Mass Incl W',
                                    value: calculated.massIncW,
                                    hint: calculated
                                        .needsHints['Mass (T) Incl W'],
                                  ),
                                  CalculatedCell(
                                    label: 'Surface Area',
                                    value: calculated.surfaceArea,
                                    hint: calculated.needsHints['Surface Area'],
                                  ),
                                  CalculatedCell(
                                    label: 'Surf Incl W',
                                    value: calculated.surfaceAreaIncW,
                                    hint: calculated
                                        .needsHints['S. Area (Inc. W)'],
                                  ),
                                  CalculatedCell(
                                    label: 'MAT COST \$',
                                    value: calculated.materialCostTotal,
                                    hint: calculated
                                        .needsHints['MATERIAL COST Total'],
                                  ),
                                  CalculatedCell(
                                    label: 'Bolt Cost',
                                    value: calculated.boltsCost,
                                    hint: calculated.needsHints['Bolt Cost'],
                                  ),
                                  CalculatedCell(
                                    label: 'PROCESSING',
                                    value: calculated.processingCost,
                                    hint: calculated
                                        .needsHints['PROCESSING Cost'],
                                  ),
                                  CalculatedCell(
                                    label: 'hrs',
                                    value: calculated.totalHours,
                                    hint: calculated.needsHints['Total hrs'],
                                  ),
                                  CalculatedCell(
                                    label: 'FAB COST \$',
                                    value: calculated.fabricationCost,
                                    hint: calculated
                                        .needsHints[r'FABRICATION COST $'],
                                  ),
                                  CalculatedCell(
                                    label: 'Rolling / Precambering',
                                    value: calculated.rollingCost,
                                  ),
                                  CalculatedCell(
                                    label: '1 COAT',
                                    value: calculated.coat1,
                                    hint: calculated.needsHints['1 COAT'],
                                  ),
                                  CalculatedCell(
                                    label: 'In-Direct',
                                    value: calculated.indirectCosts,
                                    hint: calculated
                                        .needsHints['In-Direct Costs'],
                                  ),
                                  CalculatedCell(
                                    label: 'Delivery Ld',
                                    value: calculated.deliveryLoad,
                                    hint:
                                        calculated.needsHints['Delivery Load'],
                                  ),
                                  CalculatedCell(
                                    label: 'Delivery',
                                    value: calculated.delivery,
                                    hint: calculated.needsHints['Delivery'],
                                  ),
                                  CalculatedCell(
                                    label: r'Cost $',
                                    value: calculated.costTotal,
                                    hint: calculated.needsHints[r'Cost $'],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
        loading: () => const Card(
          child: SizedBox(
            height: 100,
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
        error: (err, st) => Card(
          child: Padding(
            padding: EdgeInsets.all(AppTheme.spacing12),
            child: Text('Error: $err'),
          ),
        ),
      ),
      loading: () => const Card(
        child: SizedBox(
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (err, st) => Card(
        child: Padding(
          padding: EdgeInsets.all(AppTheme.spacing12),
          child: Text('Error: $err'),
        ),
      ),
    );
  }

  Widget _buildInputField(
    BuildContext context,
    String key,
    String label,
    String value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(fontSize: 11),
            ),
            SizedBox(width: AppTheme.spacing8 / 2),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing4,
                vertical: AppTheme.spacing4 / 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
              ),
              child: Text(
                'USER',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 9,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: AppTheme.spacing4),
        TextField(
          controller: TextEditingController(text: value),
          onChanged: (newValue) => _updateInput(key, newValue),
          decoration: InputDecoration(
            hintText: label,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusInput),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppTheme.spacing12,
              vertical: AppTheme.spacing8,
            ),
          ),
        ),
      ],
    );
  }
}

extension SteelSectionExt on List<SteelSection> {
  SteelSection? findByDesignation(String designation) {
    for (final section in this) {
      if (section.designation == designation) {
        return section;
      }
    }
    return null;
  }
}
