import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_section.dart';
import '../../../../domain/steel/steel_calculator.dart';
import '../../../../domain/steel/calculated_row.dart';

class SteelRowWidget extends ConsumerStatefulWidget {
  final SteelRow row;
  final int index;
  final String projectKey;
  final bool isExpanded;
  final Function(SteelRow) onUpdate;
  final VoidCallback onDelete;

  const SteelRowWidget({
    super.key,
    required this.row,
    required this.index,
    required this.projectKey,
    this.isExpanded = false,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  ConsumerState<SteelRowWidget> createState() => _SteelRowWidgetState();
}

class _SteelRowWidgetState extends ConsumerState<SteelRowWidget> {
  late bool _expanded;
  late Map<String, TextEditingController> _controllers;
  late Map<String, FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _expanded = widget.isExpanded;
    _controllers = {};
    _focusNodes = {};
    _initControllers();
  }

  void _initControllers() {
    final fields = [
      SteelRow.memberId,
      SteelRow.drgNo,
      SteelRow.rev,
      SteelRow.remark,
      SteelRow.steelSection,
      SteelRow.treatment,
      SteelRow.qty,
      SteelRow.unitLength,
      SteelRow.unitWidth,
      SteelRow.grout,
      SteelRow.hdBolts,
      SteelRow.chemset,
      SteelRow.turnbuckle,
      SteelRow.noOfPlates,
      SteelRow.lmWelds,
      SteelRow.hPerMem,
      SteelRow.rollingCamber,
      SteelRow.comments,
    ];

    for (final field in fields) {
      _controllers[field] = TextEditingController(
        text: widget.row.inputs[field] ?? '',
      );
      _focusNodes[field] = FocusNode();
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _updateInput(String field, String value) {
    final updatedInputs = Map<String, String>.from(widget.row.inputs);
    updatedInputs[field] = value;
    widget.onUpdate(widget.row.copyWith(inputs: updatedInputs));
  }

  @override
  Widget build(BuildContext context) {
    final sectionsAsync = ref.watch(steelSectionsProvider);
    final ratesAsync = ref.watch(steelRatesProvider(widget.projectKey));

    return sectionsAsync.when(
      data: (sections) => ratesAsync.when(
        data: (rates) {
          final sectionName = widget.row.inputs[SteelRow.steelSection] ?? '';
          final section = sections.cast<SteelSection?>().firstWhere(
            (s) => s?.designation == sectionName,
            orElse: () => null,
          );

          final calculated = SteelCalculator.calculate(
            inputs: widget.row.inputs,
            section: section,
            rates: rates,
          );

          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            ),
            child: Column(
              children: [
                _buildCollapsedHeader(context, calculated),
                if (_expanded)
                  _buildExpandedBody(context, sections, calculated),
              ],
            ),
          );
        },
        loading: () => const Card(child: CircularProgressIndicator()),
        error: (e, st) => Card(child: Text('Error: $e')),
      ),
      loading: () => const Card(child: CircularProgressIndicator()),
      error: (e, st) => Card(child: Text('Error: $e')),
    );
  }

  Widget _buildCollapsedHeader(BuildContext context, CalculatedRow calculated) {
    final memberId = widget.row.inputs[SteelRow.memberId] ?? '';
    final drgNo = widget.row.inputs[SteelRow.drgNo] ?? '';
    final section = widget.row.inputs[SteelRow.steelSection] ?? '';
    final qtyStr = widget.row.inputs[SteelRow.qty] ?? '';
    final qty = double.tryParse(qtyStr);

    return InkWell(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Row(
          children: [
            // # - light grey badge
            Container(
              width: 40,
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing8,
                vertical: AppTheme.spacing4,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
              ),
              child: Text(
                '${widget.index + 1}',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(width: AppTheme.spacing12),
            // Member ID
            Expanded(
              flex: 1,
              child: Text(
                memberId.isEmpty ? '-' : memberId,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Drg No
            Expanded(
              flex: 1,
              child: Text(
                drgNo.isEmpty ? '-' : drgNo,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Section
            Expanded(
              flex: 2,
              child: Text(
                section.isEmpty ? '-' : section,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Qty - 3 decimals, right-aligned
            Expanded(
              flex: 1,
              child: Text(
                qty != null ? qty.toStringAsFixed(3) : '-',
                textAlign: TextAlign.right,
              ),
            ),
            // Mass incl W - 3 decimals + " t"
            Expanded(
              flex: 1,
              child: Text(
                _formatMass(calculated.massIncW),
                textAlign: TextAlign.right,
              ),
            ),
            // Cost $ - AUD, bold, blue
            Expanded(
              flex: 1,
              child: Text(
                _formatCost(calculated.costTotal),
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
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: widget.onDelete,
                    tooltip: 'Delete',
                  ),
                  IconButton(
                    icon: Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _expanded = !_expanded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandedBody(
    BuildContext context,
    List<SteelSection> sections,
    CalculatedRow calculated,
  ) {
    return Padding(
      padding: EdgeInsets.all(AppTheme.spacing16),
      child: Column(
        children: [
          const Divider(),
          SizedBox(height: AppTheme.spacing16),
          // FOUR sections side by side
          LayoutBuilder(
            builder: (context, constraints) {
              final sectionWidth =
                  (constraints.maxWidth - (3 * AppTheme.spacing16)) / 4;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: sectionWidth,
                    child: _buildIdentificationSection(context),
                  ),
                  SizedBox(width: AppTheme.spacing16),
                  SizedBox(
                    width: sectionWidth,
                    child: _buildSectionSection(context, sections),
                  ),
                  SizedBox(width: AppTheme.spacing16),
                  SizedBox(
                    width: sectionWidth,
                    child: _buildQuantitiesSection(context),
                  ),
                  SizedBox(width: AppTheme.spacing16),
                  SizedBox(
                    width: sectionWidth,
                    child: _buildAddOnsSection(context),
                  ),
                ],
              );
            },
          ),
          SizedBox(height: AppTheme.spacing24),
          // 23 CALCULATED fields - auto-fit grid
          _buildCalculatedGrid(context, calculated),
        ],
      ),
    );
  }

  Widget _buildIdentificationSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('IDENTIFICATION'),
        SizedBox(height: AppTheme.spacing12),
        _buildInputField(context, 'Member ID', SteelRow.memberId),
        SizedBox(height: AppTheme.spacing12),
        _buildInputField(context, 'Drg No.', SteelRow.drgNo),
        SizedBox(height: AppTheme.spacing12),
        _buildInputField(context, 'Rev', SteelRow.rev),
        SizedBox(height: AppTheme.spacing12),
        _buildInputField(context, 'Remark', SteelRow.remark),
      ],
    );
  }

  Widget _buildSectionSection(
    BuildContext context,
    List<SteelSection> sections,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('SECTION'),
        SizedBox(height: AppTheme.spacing12),
        _buildSectionPicker(context, sections),
        SizedBox(height: AppTheme.spacing12),
        _buildTreatmentPicker(context),
      ],
    );
  }

  Widget _buildQuantitiesSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('QUANTITIES'),
        SizedBox(height: AppTheme.spacing12),
        _buildInputField(context, 'QTY', SteelRow.qty),
        SizedBox(height: AppTheme.spacing12),
        _buildInputField(
          context,
          'Unit Length',
          SteelRow.unitLength,
          suffix: 'm',
        ),
        SizedBox(height: AppTheme.spacing12),
        _buildInputField(context, 'Unit Width', SteelRow.unitWidth),
      ],
    );
  }

  Widget _buildAddOnsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('ADD-ONS'),
        SizedBox(height: AppTheme.spacing12),
        // 3 columns x 3 rows grid
        Row(
          children: [
            Expanded(child: _buildInputField(context, 'Grout', SteelRow.grout)),
            SizedBox(width: AppTheme.spacing8),
            Expanded(
              child: _buildInputField(context, 'HD Bolts', SteelRow.hdBolts),
            ),
            SizedBox(width: AppTheme.spacing8),
            Expanded(
              child: _buildInputField(context, 'Chemset', SteelRow.chemset),
            ),
          ],
        ),
        SizedBox(height: AppTheme.spacing12),
        Row(
          children: [
            Expanded(
              child: _buildInputField(
                context,
                'Turnbuckle',
                SteelRow.turnbuckle,
              ),
            ),
            SizedBox(width: AppTheme.spacing8),
            Expanded(
              child: _buildInputField(
                context,
                'No. of Plates',
                SteelRow.noOfPlates,
              ),
            ),
            SizedBox(width: AppTheme.spacing8),
            Expanded(
              child: _buildInputField(
                context,
                'LM Welds',
                SteelRow.lmWelds,
                suffix: 'm',
              ),
            ),
          ],
        ),
        SizedBox(height: AppTheme.spacing12),
        Row(
          children: [
            Expanded(
              child: _buildInputField(context, 'h/mem', SteelRow.hPerMem),
            ),
            SizedBox(width: AppTheme.spacing8),
            Expanded(
              child: _buildInputField(
                context,
                'Rolling/Camber',
                SteelRow.rollingCamber,
                suffix: '\$',
              ),
            ),
            SizedBox(width: AppTheme.spacing8),
            Expanded(
              child: _buildInputField(context, 'Comments', SteelRow.comments),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.spacing8,
        vertical: AppTheme.spacing4,
      ),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: AppColors.primaryBlue, width: 3),
        ),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildInputField(
    BuildContext context,
    String label,
    String field, {
    String? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            SizedBox(width: AppTheme.spacing4),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing4,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(2),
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
        SizedBox(
          height: 40,
          child: TextField(
            controller: _controllers[field],
            focusNode: _focusNodes[field],
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing12,
                vertical: AppTheme.spacing8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                borderSide: BorderSide(color: AppColors.primaryBlue, width: 2),
              ),
              suffixText: suffix,
            ),
            onChanged: (value) => _updateInput(field, value),
            onSubmitted: (_) => _focusNext(field),
          ),
        ),
      ],
    );
  }

  void _focusNext(String currentField) {
    final fields = _focusNodes.keys.toList();
    final currentIndex = fields.indexOf(currentField);
    if (currentIndex >= 0 && currentIndex < fields.length - 1) {
      _focusNodes[fields[currentIndex + 1]]!.requestFocus();
    }
  }

  Widget _buildSectionPicker(
    BuildContext context,
    List<SteelSection> sections,
  ) {
    final currentValue = widget.row.inputs[SteelRow.steelSection] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Steel Section & Size',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            SizedBox(width: AppTheme.spacing4),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing4,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(2),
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
        SizedBox(
          height: 40,
          child: DropdownButtonFormField<String>(
            initialValue: currentValue.isEmpty ? null : currentValue,
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing12,
                vertical: AppTheme.spacing8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
              ),
              prefixIcon: const Icon(Icons.search, size: 16),
            ),
            isExpanded: true,
            items: sections.map((section) {
              return DropdownMenuItem(
                value: section.designation,
                child: Text('${section.designation} . ${section.kgPerM}'),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                _updateInput(SteelRow.steelSection, value);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTreatmentPicker(BuildContext context) {
    final currentValue = widget.row.inputs[SteelRow.treatment] ?? '';

    final treatments = [
      ('', 'None (black steel)'),
      ('1', '1 - Zinc Primed, 1 coat (75um) . \$750/t'),
      ('2', '2 - Paint, 2 coats . \$1,550/t'),
      ('3', '3 - Paint, 3 coats (to 275um) . \$3,600/t'),
      ('g', 'g - Hot-dip galvanised (HDG) . \$1,550/t'),
      ('d', 'd - Double-dipped HDG . \$2,325/t'),
      ('f', 'f - Fire Rating . \$2,325/t'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Type of Surface Treatment',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            SizedBox(width: AppTheme.spacing4),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing4,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(2),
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
        SizedBox(
          height: 40,
          child: DropdownButtonFormField<String>(
            initialValue: currentValue,
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing12,
                vertical: AppTheme.spacing8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
              ),
            ),
            isExpanded: true,
            items: treatments.map((treatment) {
              return DropdownMenuItem(
                value: treatment.$1,
                child: Text(treatment.$2),
              );
            }).toList(),
            onChanged: (value) {
              _updateInput(SteelRow.treatment, value ?? '');
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCalculatedGrid(BuildContext context, CalculatedRow calculated) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minCellWidth = 170.0;
        final cols = (constraints.maxWidth / minCellWidth).floor().clamp(1, 6);
        final cellWidth = constraints.maxWidth / cols;

        final fields = [
          ('Mat Type', calculated.matType),
          ('λ Length', calculated.sLength),
          ('Kg/m', calculated.kgPerM),
          ('Area/m', calculated.areaPerM),
          ('Mass (T)', calculated.mass),
          ('Surface Area', calculated.surfaceArea),
          ('Mass (T) Incl W', calculated.massIncW),
          ('S. Area (Inc. W)', calculated.surfaceAreaIncW),
          ('S.AREA/W/CONN', calculated.lm),
          ('MATERIAL COST \$/ton', calculated.materialCostPerTon),
          ('MATERIAL COST Total', calculated.materialCostTotal),
          ('Bolt Cost', calculated.boltsCost),
          ('PROCESSING Cost', calculated.processingCost),
          ('Man Hours', calculated.totalHours),
          ('Feb/Cost', calculated.fabricationCost),
          ('Rolling/Precambering Cost', calculated.rollingCost),
          ('1 COAT', calculated.coat1),
          ('2 COAT', calculated.coat2),
          ('3 COAT', calculated.coat3),
          ('GALV', calculated.galv),
          ('In-Direct Costs', calculated.indirectCosts),
          ('Delivery Load', calculated.deliveryLoad),
          ('Delivery', calculated.delivery),
          ('Cost \$', calculated.costTotal),
        ];

        return Wrap(
          spacing: AppTheme.spacing12,
          runSpacing: AppTheme.spacing12,
          children: fields.map((field) {
            return SizedBox(
              width: cellWidth - AppTheme.spacing12,
              child: _buildCalculatedCell(
                context,
                field.$1,
                field.$2,
                calculated.needsHints,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildCalculatedCell(
    BuildContext context,
    String label,
    dynamic value,
    Map<String, String> hints,
  ) {
    final isCheck = value == 'CHECK' || value.toString() == 'CHECK';
    final hint = hints[label];

    return Container(
      padding: EdgeInsets.all(AppTheme.spacing12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5F8),
        borderRadius: BorderRadius.circular(AppTheme.radiusInput),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.lock_outline,
                size: 12,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacing8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isCheck ? '-' : _formatValue(value),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              SizedBox(width: AppTheme.spacing4),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppTheme.spacing4,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.textSecondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  'AUTO',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (hint != null && hint.isNotEmpty) ...[
            SizedBox(height: AppTheme.spacing4),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing4,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF7C600).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text(
                'Needs: $hint',
                style: const TextStyle(fontSize: 9, color: Color(0xFFC77700)),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatValue(dynamic value) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    if (value is String) return value;
    if (value is double) return value.toStringAsFixed(3);
    return value.toString();
  }

  String _formatMass(dynamic value) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    final num = value is double ? value : double.tryParse(value.toString());
    if (num == null) return '-';
    return '${num.toStringAsFixed(3)} t';
  }

  String _formatCost(dynamic value) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    final num = value is double ? value : double.tryParse(value.toString());
    if (num == null) return '-';
    return '\$${num.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
  }
}
