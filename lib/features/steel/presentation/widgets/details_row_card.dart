import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../data/models/project.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_section.dart';
import '../../../../domain/steel/steel_calculator.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../features/project_details/utils/status_tint.dart';

/// Card for a row in Details screen - uses status-based tinting
class DetailsRowCard extends ConsumerStatefulWidget {
  final SteelRow row;
  final Project? project;
  final double screenWidth;
  final bool isExpanded;

  const DetailsRowCard({
    super.key,
    required this.row,
    required this.project,
    required this.screenWidth,
    this.isExpanded = false,
  });

  @override
  ConsumerState<DetailsRowCard> createState() => _DetailsRowCardState();
}

class _DetailsRowCardState extends ConsumerState<DetailsRowCard> {
  late bool _expanded;
  late bool _editable;

  @override
  void initState() {
    super.initState();
    _expanded = widget.isExpanded;
    _editable = false;
  }

  @override
  void didUpdateWidget(DetailsRowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isExpanded != widget.isExpanded) {
      _expanded = widget.isExpanded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sectionAsync = ref.watch(steelSectionsProvider);
    final ratesAsync = ref.watch(steelRatesProvider(widget.row.projectKey));
    final tint = widget.project != null
        ? StatusTint.of(widget.project!.status)
        : StatusTint.of(ProjectStatus.open);

    return sectionAsync.when(
      data: (sections) => ratesAsync.when(
        data: (rates) {
          final memberId = widget.row.inputs[SteelRow.memberId] ?? '';
          final drgNo = widget.row.inputs[SteelRow.drgNo] ?? '';
          final sectionName = widget.row.inputs[SteelRow.steelSection] ?? '';
          final qtyStr = widget.row.inputs[SteelRow.qty] ?? '';

          final section = sections.findByDesignation(sectionName);
          final calculated = SteelCalculator.calculate(
            inputs: widget.row.inputs,
            section: section,
            rates: rates,
          );

          final qty = double.tryParse(qtyStr);
          final mass = calculated.mass is double
              ? calculated.mass as double
              : null;
          final costTotal = calculated.costTotal is double
              ? calculated.costTotal as double
              : null;

          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            ),
            color: tint.cardBg,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                border: Border(
                  left: BorderSide(color: tint.leftBarColor, width: 5),
                ),
              ),
              child: Column(
                children: [
                  // Header - collapsed view
                  InkWell(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Padding(
                      padding: EdgeInsets.all(AppTheme.spacing16),
                      child: Row(
                        children: [
                          // #
                          Container(
                            width: 40,
                            padding: EdgeInsets.symmetric(
                              horizontal: AppTheme.spacing8,
                              vertical: AppTheme.spacing4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusInput,
                              ),
                            ),
                            child: Text(
                              '${widget.row.orderIndex + 1}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AppColors.textPrimary),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          SizedBox(width: AppTheme.spacing12),
                          // PROJECT - displayId (blue bold) + status chip below (~180px)
                          SizedBox(
                            width: 180,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.project?.displayId ?? '-',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.primaryBlue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                SizedBox(height: AppTheme.spacing4),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppTheme.spacing8,
                                    vertical: 2,
                                  ),
                                  decoration: tint.chipDecoration(),
                                  child: Text(
                                    _getStatusLabel(widget.project?.status),
                                    style: tint.chipTextStyle(10),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // MEMBER ID
                          Expanded(
                            flex: 1,
                            child: Text(
                              memberId.isEmpty ? '-' : memberId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // DRG NO. (hide below 1000px)
                          if (widget.screenWidth > 1000)
                            Expanded(
                              flex: 1,
                              child: Text(
                                drgNo.isEmpty ? '-' : drgNo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          // SECTION
                          Expanded(
                            flex: 2,
                            child: Text(
                              sectionName.isEmpty ? '-' : sectionName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // QTY (hide below 1000px)
                          if (widget.screenWidth > 1000)
                            Expanded(
                              flex: 1,
                              child: Text(
                                qty != null ? qty.toStringAsFixed(3) : '-',
                                textAlign: TextAlign.right,
                              ),
                            ),
                          // MASS (T) (hide below 1280px)
                          if (widget.screenWidth > 1280)
                            Expanded(
                              flex: 1,
                              child: Text(
                                mass != null
                                    ? '${mass.toStringAsFixed(3)} t'
                                    : '-',
                                textAlign: TextAlign.right,
                              ),
                            ),
                          // COST $
                          Expanded(
                            flex: 1,
                            child: Text(
                              costTotal != null
                                  ? _formatCurrency(costTotal)
                                  : '-',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // ACTIONS
                          SizedBox(
                            width: 100,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    _editable
                                        ? Icons.edit
                                        : Icons.edit_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      setState(() => _editable = !_editable),
                                  tooltip: _editable ? 'Read-only' : 'Edit',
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
                  // Expanded body - 4 sections + 23 calculated fields
                  if (_expanded)
                    Padding(
                      padding: EdgeInsets.all(AppTheme.spacing16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Divider(),
                          SizedBox(height: AppTheme.spacing16),
                          // Note about editing
                          if (!_editable)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: AppTheme.spacing12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.lock_outline,
                                    size: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                  SizedBox(width: AppTheme.spacing8),
                                  Text(
                                    'Read-only. Click pencil to edit.',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          // 4 sections side by side
                          _buildFourSections(context),
                          SizedBox(height: AppTheme.spacing24),
                          // 23 calculated fields grid
                          _buildCalculatedGrid(context, calculated),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
        loading: () => const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
        error: (e, st) => Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('Error loading rates: $e'),
          ),
        ),
      ),
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (e, st) => Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Error loading sections: $e'),
        ),
      ),
    );
  }

  Widget _buildFourSections(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sectionWidth =
            (constraints.maxWidth - (3 * AppTheme.spacing16)) / 4;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: sectionWidth,
              child: _buildSection('IDENTIFICATION', [
                _buildField('Member ID', SteelRow.memberId),
                _buildField('Drg No.', SteelRow.drgNo),
                _buildField('Rev', SteelRow.rev),
                _buildField('Remark', SteelRow.remark),
              ]),
            ),
            SizedBox(width: AppTheme.spacing16),
            SizedBox(
              width: sectionWidth,
              child: _buildSection('SECTION', [
                _buildField('Steel Section & Size', SteelRow.steelSection),
                _buildField('Type of Surface Treatment', SteelRow.treatment),
              ]),
            ),
            SizedBox(width: AppTheme.spacing16),
            SizedBox(
              width: sectionWidth,
              child: _buildSection('QUANTITIES', [
                _buildField('QTY', SteelRow.qty),
                _buildField('Unit Length', SteelRow.unitLength),
                _buildField('Unit Width', SteelRow.unitWidth),
              ]),
            ),
            SizedBox(width: AppTheme.spacing16),
            SizedBox(
              width: sectionWidth,
              child: _buildSection('ADD-ONS', [
                _buildField('Grout', SteelRow.grout),
                _buildField('HD Bolts', SteelRow.hdBolts),
                _buildField('Chemset', SteelRow.chemset),
                _buildField('Turnbuckle', SteelRow.turnbuckle),
                _buildField('No. of Plates', SteelRow.noOfPlates),
                _buildField('LM Welds', SteelRow.lmWelds),
                _buildField('h/mem', SteelRow.hPerMem),
                _buildField('Rolling/Camber', SteelRow.rollingCamber),
                _buildField('Comments', SteelRow.comments),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSection(String title, List<Widget> fields) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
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
        ),
        SizedBox(height: AppTheme.spacing12),
        ...fields,
      ],
    );
  }

  Widget _buildField(String label, String field) {
    final value = widget.row.inputs[field] ?? '';
    return Padding(
      padding: EdgeInsets.only(bottom: AppTheme.spacing12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          SizedBox(height: AppTheme.spacing4),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: AppTheme.spacing12,
              vertical: AppTheme.spacing8,
            ),
            decoration: BoxDecoration(
              color: _editable ? Colors.white : const Color(0xFFF3F5F8),
              borderRadius: BorderRadius.circular(AppTheme.radiusInput),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Text(
              value.isEmpty ? '-' : value,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatedGrid(BuildContext context, dynamic calculated) {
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final minCellWidth = 170.0;
        final cols = (constraints.maxWidth / minCellWidth).floor().clamp(1, 6);
        final cellWidth = constraints.maxWidth / cols;

        return Wrap(
          spacing: AppTheme.spacing12,
          runSpacing: AppTheme.spacing12,
          children: fields.map((field) {
            return SizedBox(
              width: cellWidth - AppTheme.spacing12,
              child: _buildCalculatedCell(context, field.$1, field.$2),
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
  ) {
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
                  _formatValue(value),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.right,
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
        ],
      ),
    );
  }

  String _formatValue(dynamic value) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    if (value is String) return value;
    return NumberFormatter.fmt(value);
  }

  String _formatCurrency(double value) {
    return NumberFormatter.currency(value);
  }

  String _getStatusLabel(ProjectStatus? status) {
    if (status == null) return 'Open';
    switch (status) {
      case ProjectStatus.open:
        return 'Open';
      case ProjectStatus.rfq:
        return 'RFQ';
      case ProjectStatus.live:
        return 'Live';
      case ProjectStatus.postTenderRevision:
        return 'Post Tender Rev';
      case ProjectStatus.onHold:
        return 'On Hold';
      case ProjectStatus.successful:
        return 'Successful';
      case ProjectStatus.unsuccessful:
        return 'Unsuccessful';
    }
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
