import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/purlin_providers.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../core/providers/activity_log_provider.dart';
import '../../../../data/models/activity_log.dart';
import '../../../../domain/purlin/purlin_row.dart';
import '../../../../domain/purlins/purlin_section.dart';
import '../../../../domain/purlin/purlin_calculator.dart';

class SavedPurlinEntriesCard extends ConsumerWidget {
  final String projectKey;
  final double installRate;
  final double purlinFactor;

  const SavedPurlinEntriesCard({
    super.key,
    required this.projectKey,
    this.installRate = 10,
    this.purlinFactor = 1.10,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rowsAsync = ref.watch(purlinRowsProvider(projectKey));
    final sectionsAsync = ref.watch(purlinSectionsProvider);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saved Entries',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: AppTheme.spacing16),
            rowsAsync.when(
              skipLoadingOnReload: true,
              data: (rows) => sectionsAsync.when(
                skipLoadingOnReload: true,
                data: (sections) {
                  if (rows.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppTheme.spacing24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 48,
                              color: AppColors.textSecondary.withValues(
                                alpha: 0.5,
                              ),
                            ),
                            SizedBox(height: AppTheme.spacing8),
                            Text(
                              'No saved entries',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // Group by building
                  final buildingsMap = <String, Map<String, List<PurlinRow>>>{};
                  for (final row in rows) {
                    final building = row.buildingLabel ?? 'No Building';
                    buildingsMap.putIfAbsent(building, () => {});
                    buildingsMap[building]!.putIfAbsent(row.entryId, () => []);
                    buildingsMap[building]![row.entryId]!.add(row);
                  }

                  // All saved rows flat list for grand total
                  final allRows = rows.toList();

                  return Column(
                    children: [
                      ...buildingsMap.entries.map(
                        (e) => _buildBuildingGroup(
                          context,
                          ref,
                          e.key,
                          e.value,
                          sections,
                        ),
                      ),
                      _buildGrandTotalTable(context, allRows, sections),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => Text(
                  'Error: $e',
                  style: TextStyle(color: AppColors.danger),
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) =>
                  Text('Error: $e', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuildingGroup(
    BuildContext context,
    WidgetRef ref,
    String buildingLabel,
    Map<String, List<PurlinRow>> entriesMap,
    List<PurlinSection> sections,
  ) {
    final allRowsInBuilding = <PurlinRow>[];
    for (final rows in entriesMap.values) {
      allRowsInBuilding.addAll(rows);
    }

    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacing24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Blue banner matching steel tonnage style with edit button
          Container(
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1d4ed8), Color(0xFF1e3a8a)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '🏗  Building $buildingLabel Calculations',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(width: 12),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _showEditBuildingLabelDialog(
                      context,
                      ref,
                      buildingLabel,
                      allRowsInBuilding,
                    ),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit, size: 14, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'Edit',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          _buildBuildingTable(context, ref, allRowsInBuilding, sections),
        ],
      ),
    );
  }

  Widget _buildBuildingTable(
    BuildContext context,
    WidgetRef ref,
    List<PurlinRow> rows,
    List<PurlinSection> sections,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const columnLabels = [
      'Sr#',
      'Drg',
      'Rev',
      'Section',
      'KG/M',
      'Qty',
      'Spacing',
      'Span',
      'Length',
      'Total LM',
      r'$/M',
      'Wt. (Kgs)',
      'Supply',
      'Install',
      'Total',
      'Actions',
    ];
    const baseColumnWidths = <double>[
      50,
      78,
      63,
      98,
      78,
      63,
      88,
      88,
      88,
      98,
      78,
      98,
      98,
      88,
      98,
      93,
    ];

    // Accumulate totals for ALL columns
    double tKgM = 0, tQty = 0, tSpacing = 0, tSpan = 0, tLength = 0;
    double tTotalLM = 0, tDollarPerM = 0, tWeightKg = 0;
    double tSupplyCost = 0, tInstallRate = 0, tTotalCost = 0;

    for (final row in rows) {
      final sectionName = row.inputs[PurlinRow.section] ?? '';
      final section = sections.cast<PurlinSection?>().firstWhere(
        (s) => s?.section == sectionName,
        orElse: () => null,
      );
      final c = PurlinCalculator.calculateFromPurlinSection(
        inputs: row.inputs,
        section: section,
        projectSettings: {
          'purlinFactor': purlinFactor,
          'installRate': installRate,
        },
      );
      if (c.kgPerM is num) tKgM += (c.kgPerM as num).toDouble();
      if (c.qty != null) tQty += c.qty!.toDouble();
      if (c.totalLM != null) tTotalLM += c.totalLM!;
      if (c.weightKg != null) tWeightKg += c.weightKg!;
      if (c.supplyCost != null) tSupplyCost += c.supplyCost!;
      if (c.totalCost != null) tTotalCost += c.totalCost!;
      if (c.dollarPerM != null) tDollarPerM += c.dollarPerM!;
      if (c.installRate != null) tInstallRate += c.installRate!;

      // Sum input fields
      final spacing =
          double.tryParse(row.inputs[PurlinRow.spacing] ?? '0') ?? 0;
      final span = double.tryParse(row.inputs[PurlinRow.span] ?? '0') ?? 0;
      final length = double.tryParse(row.inputs[PurlinRow.length] ?? '0') ?? 0;
      tSpacing += spacing;
      tSpan += span;
      tLength += length;
    }

    // Total row style
    final totalStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: Colors.white,
    );
    final totalCostStyle = totalStyle.copyWith(fontSize: 12);

    // Build total as a proper DataRow so columns are always aligned
    final totalRow = DataRow(
      color: WidgetStateProperty.all(const Color(0xFFef4444)),
      cells: [
        _totalCell('TOTAL', totalStyle),
        _totalCell('', totalStyle), // Drg
        _totalCell('', totalStyle), // Rev
        _totalCell('', totalStyle), // Section
        _totalCell(tKgM.toStringAsFixed(3), totalStyle),
        _totalCell(tQty.toStringAsFixed(0), totalStyle),
        _totalCell(tSpacing.toStringAsFixed(2), totalStyle),
        _totalCell(tSpan.toStringAsFixed(2), totalStyle),
        _totalCell(tLength.toStringAsFixed(2), totalStyle),
        _totalCell(tTotalLM.toStringAsFixed(1), totalStyle),
        _totalCell(tDollarPerM.toStringAsFixed(2), totalStyle),
        _totalCell(tWeightKg.toStringAsFixed(1), totalStyle),
        _totalCell('\$${tSupplyCost.toStringAsFixed(0)}', totalStyle),
        _totalCell(tInstallRate.toStringAsFixed(2), totalStyle),
        _totalCell('\$${tTotalCost.toStringAsFixed(0)}', totalCostStyle),
        _totalCell('', totalStyle), // Actions
      ],
    );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columnWidths = _fitColumnWidths(
            constraints.maxWidth,
            baseColumnWidths,
          );
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 42,
              dataRowMinHeight: 32,
              dataRowMaxHeight: 32,
              horizontalMargin: 8,
              columnSpacing: 10,
              headingRowColor: WidgetStateProperty.all(const Color(0xFF1e3a8a)),
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: isDark
                      ? const Color(0xFF33404c)
                      : const Color(0xFFbfdbfe),
                  width: 1,
                ),
              ),
              columns: [
                for (var index = 0; index < columnLabels.length; index++)
                  _buildColumn(columnLabels[index], columnWidths[index]),
              ],
              rows: [
                ...rows.asMap().entries.map(
                  (entry) => _buildDataRow(
                    context,
                    ref,
                    entry.value,
                    entry.key,
                    sections,
                    isDark,
                    columnWidths,
                  ),
                ),
                totalRow,
              ],
            ),
          );
        },
      ),
    );
  }

  List<double> _fitColumnWidths(
    double availableWidth,
    List<double> baseWidths,
  ) {
    final baseTotal = baseWidths.fold<double>(
      0,
      (total, width) => total + width,
    );
    const tableSpacing = 10.0;
    const tableMargins = 16.0;
    final extraWidth = availableWidth.isFinite
        ? availableWidth -
              baseTotal -
              tableSpacing * (baseWidths.length - 1) -
              tableMargins
        : 0.0;
    if (extraWidth <= 0) return baseWidths;
    final widthPerColumn = extraWidth / baseWidths.length;
    return baseWidths.map((width) => width + widthPerColumn).toList();
  }

  DataCell _totalCell(String text, TextStyle style) {
    return DataCell(
      Center(
        child: Text(
          text,
          style: style,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  DataColumn _buildColumn(String label, double width) {
    return DataColumn(
      label: SizedBox(
        width: width,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  DataRow _buildDataRow(
    BuildContext context,
    WidgetRef ref,
    PurlinRow row,
    int index,
    List<PurlinSection> sections,
    bool isDark,
    List<double> columnWidths,
  ) {
    // Get section
    final sectionName = row.inputs[PurlinRow.section] ?? '';
    final section = sections.cast<PurlinSection?>().firstWhere(
      (s) => s?.section == sectionName,
      orElse: () => null,
    );

    // Calculate using PurlinSection
    final calculated = PurlinCalculator.calculateFromPurlinSection(
      inputs: row.inputs,
      section: section,
      projectSettings: {
        'purlinFactor': purlinFactor,
        'installRate': installRate,
      },
    );

    final cellStyle = TextStyle(fontSize: 11, fontWeight: FontWeight.w600);

    return DataRow(
      color: WidgetStateProperty.all(
        index.isEven
            ? (isDark ? const Color(0xFF0f172a) : const Color(0xFFf0f9ff))
            : (isDark ? const Color(0xFF1e293b) : Colors.white),
      ),
      cells: [
        _buildCell((index + 1).toString(), columnWidths[0], cellStyle),
        _buildCell(row.inputs[PurlinRow.drg] ?? '', columnWidths[1], cellStyle),
        _buildCell(row.inputs[PurlinRow.rev] ?? '', columnWidths[2], cellStyle),
        _buildCell(sectionName, columnWidths[3], cellStyle),
        _buildCell(
          calculated.kgPerM?.toStringAsFixed(2) ?? '—',
          columnWidths[4],
          cellStyle,
        ),
        _buildCell(
          calculated.qty?.toString() ?? '—',
          columnWidths[5],
          cellStyle,
        ),
        _buildCell(
          row.inputs[PurlinRow.spacing] ?? '',
          columnWidths[6],
          cellStyle,
        ),
        _buildCell(
          row.inputs[PurlinRow.span] ?? '',
          columnWidths[7],
          cellStyle,
        ),
        _buildCell(
          row.inputs[PurlinRow.length] ?? '',
          columnWidths[8],
          cellStyle,
        ),
        _buildCell(
          calculated.totalLM?.toStringAsFixed(3) ?? '—',
          columnWidths[9],
          cellStyle,
        ),
        _buildCell(
          calculated.dollarPerM?.toStringAsFixed(2) ?? '—',
          columnWidths[10],
          cellStyle,
        ),
        _buildCell(
          calculated.weightKg?.toStringAsFixed(1) ?? '—',
          columnWidths[11],
          cellStyle,
        ),
        _buildCell(
          calculated.supplyCost != null
              ? '\$${calculated.supplyCost!.toStringAsFixed(0)}'
              : '—',
          columnWidths[12],
          cellStyle,
        ),
        _buildCell(
          calculated.installRate?.toStringAsFixed(2) ?? '—',
          columnWidths[13],
          cellStyle,
        ),
        _buildCell(
          calculated.totalCost != null
              ? '\$${calculated.totalCost!.toStringAsFixed(0)}'
              : '—',
          columnWidths[14],
          cellStyle.copyWith(
            color: AppColors.primaryBlue,
            fontWeight: FontWeight.w700,
          ),
        ),
        DataCell(
          SizedBox(
            width: columnWidths[15],
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.edit,
                    size: 14,
                    color: AppColors.primaryBlue,
                  ),
                  onPressed: () => _showEditDialog(context, ref, row, sections),
                  padding: EdgeInsets.all(2),
                  constraints: BoxConstraints(minWidth: 24, minHeight: 24),
                  tooltip: 'Edit',
                ),
                IconButton(
                  icon: Icon(Icons.delete, size: 14, color: AppColors.danger),
                  onPressed: () => _deleteRow(context, ref, row),
                  padding: EdgeInsets.all(2),
                  constraints: BoxConstraints(minWidth: 24, minHeight: 24),
                  tooltip: 'Delete',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  DataCell _buildCell(String value, double width, TextStyle style) {
    return DataCell(
      SafeTooltip(
        message: value,
        waitDuration: const Duration(milliseconds: 500),
        child: SizedBox(
          width: width,
          child: Center(
            child: Text(
              value,
              style: style,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    WidgetRef ref,
    PurlinRow row,
    List<PurlinSection> sections,
  ) async {
    // Create controllers with current values
    final controllers = {
      PurlinRow.drg: TextEditingController(
        text: row.inputs[PurlinRow.drg] ?? '',
      ),
      PurlinRow.rev: TextEditingController(
        text: row.inputs[PurlinRow.rev] ?? '',
      ),
      PurlinRow.section: TextEditingController(
        text: row.inputs[PurlinRow.section] ?? '',
      ),
      PurlinRow.spacing: TextEditingController(
        text: row.inputs[PurlinRow.spacing] ?? '',
      ),
      PurlinRow.span: TextEditingController(
        text: row.inputs[PurlinRow.span] ?? '',
      ),
      PurlinRow.length: TextEditingController(
        text: row.inputs[PurlinRow.length] ?? '',
      ),
    };

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Purlin Row'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildEditField('Drg', controllers[PurlinRow.drg]!),
                SizedBox(height: 12),
                _buildEditField('Rev', controllers[PurlinRow.rev]!),
                SizedBox(height: 12),
                _buildSectionAutocomplete(
                  controllers[PurlinRow.section]!,
                  sections,
                ),
                SizedBox(height: 12),
                _buildEditField('Spacing (m)', controllers[PurlinRow.spacing]!),
                SizedBox(height: 12),
                _buildEditField('Span (m)', controllers[PurlinRow.span]!),
                SizedBox(height: 12),
                _buildEditField('Length (m)', controllers[PurlinRow.length]!),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              for (final controller in controllers.values) {
                controller.dispose();
              }
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Create updated row with new values
              final updatedInputs = {
                PurlinRow.drg: controllers[PurlinRow.drg]!.text,
                PurlinRow.rev: controllers[PurlinRow.rev]!.text,
                PurlinRow.section: controllers[PurlinRow.section]!.text,
                PurlinRow.spacing: controllers[PurlinRow.spacing]!.text,
                PurlinRow.span: controllers[PurlinRow.span]!.text,
                PurlinRow.length: controllers[PurlinRow.length]!.text,
              };

              final updatedRow = row.copyWith(
                inputs: updatedInputs,
                updatedAt: DateTime.now(),
              );

              try {
                await ref
                    .read(purlinRowRepositoryProvider)
                    .updateRow(
                      before: row,
                      after: updatedRow,
                      userUid: 'current',
                    );

                // Get project name for logging
                final projectsAsync = ref.read(watchProjectsProvider);
                String? projectName;
                await projectsAsync.whenData((projects) {
                  final project = projects.cast().firstWhere(
                    (p) => p?.projectKey == row.projectKey,
                    orElse: () => null,
                  );
                  projectName = project?.name;
                });

                // Log activity
                await ref
                    .read(activityLogControllerProvider.notifier)
                    .logAction(
                      action: ActivityAction.purlinsEdited,
                      description:
                          'Updated purlin row in project ${projectName ?? row.projectKey}',
                      projectKey: row.projectKey,
                      projectName: projectName,
                      changes: {
                        'rowId': row.id,
                        'section': updatedInputs[PurlinRow.section],
                      },
                      status: 'Success',
                    );

                for (final controller in controllers.values) {
                  controller.dispose();
                }

                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Row updated successfully'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error updating row: $e'),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionAutocomplete(
    TextEditingController controller,
    List<PurlinSection> sections,
  ) {
    return Autocomplete<String>(
      initialValue: TextEditingValue(text: controller.text),
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text.isEmpty) {
          return sections.map((s) => s.section);
        }
        final searchLower = textEditingValue.text.toLowerCase();
        return sections
            .where((s) => s.section.toLowerCase().contains(searchLower))
            .map((s) => s.section);
      },
      onSelected: (String selection) {
        controller.text = selection;
      },
      fieldViewBuilder: (context, fieldController, focusNode, onSubmit) {
        fieldController.text = controller.text;
        fieldController.addListener(() {
          controller.text = fieldController.text;
        });

        return TextField(
          controller: fieldController,
          focusNode: focusNode,
          decoration: const InputDecoration(
            labelText: 'Section',
            border: OutlineInputBorder(),
            suffixIcon: Icon(Icons.search),
            isDense: true,
          ),
        );
      },
    );
  }

  Widget _buildEditField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
    );
  }

  Widget _buildGrandTotalTable(
    BuildContext context,
    List<PurlinRow> allRows,
    List<PurlinSection> sections,
  ) {
    double gtKgM = 0, gtQty = 0, gtSpacing = 0, gtSpan = 0, gtLength = 0;
    double gtTotalLM = 0, gtDollarPerM = 0, gtWeightKg = 0;
    double gtSupplyCost = 0, gtInstallRate = 0, gtTotalCost = 0;

    for (final row in allRows) {
      final sectionName = row.inputs[PurlinRow.section] ?? '';
      final section = sections.cast<PurlinSection?>().firstWhere(
        (s) => s?.section == sectionName,
        orElse: () => null,
      );
      final c = PurlinCalculator.calculateFromPurlinSection(
        inputs: row.inputs,
        section: section,
        projectSettings: {
          'purlinFactor': purlinFactor,
          'installRate': installRate,
        },
      );
      if (c.kgPerM is num) gtKgM += (c.kgPerM as num).toDouble();
      if (c.qty != null) gtQty += c.qty!.toDouble();
      if (c.totalLM != null) gtTotalLM += c.totalLM!;
      if (c.weightKg != null) gtWeightKg += c.weightKg!;
      if (c.supplyCost != null) gtSupplyCost += c.supplyCost!;
      if (c.totalCost != null) gtTotalCost += c.totalCost!;
      if (c.dollarPerM != null) gtDollarPerM += c.dollarPerM!;
      if (c.installRate != null) gtInstallRate += c.installRate!;

      final spacing =
          double.tryParse(row.inputs[PurlinRow.spacing] ?? '0') ?? 0;
      final span = double.tryParse(row.inputs[PurlinRow.span] ?? '0') ?? 0;
      final length = double.tryParse(row.inputs[PurlinRow.length] ?? '0') ?? 0;
      gtSpacing += spacing;
      gtSpan += span;
      gtLength += length;
    }

    final hStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w700,
      fontSize: 11,
    );
    final vStyle = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 12,
      color: Colors.black87,
    );
    final costStyle = TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: 13,
      color: const Color(0xFFdc2626),
    );

    return Padding(
      padding: EdgeInsets.only(
        top: AppTheme.spacing16,
        bottom: AppTheme.spacing32,
      ),
      child: Column(
        children: [
          // Red gradient banner
          Container(
            padding: EdgeInsets.symmetric(vertical: AppTheme.spacing12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFef4444), Color(0xFFb91c1c)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '★  GRAND TOTAL — ALL BUILDINGS  ★',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          SizedBox(height: AppTheme.spacing12),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFef4444), width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFdc2626),
                ),
                dataRowColor: WidgetStateProperty.all(const Color(0xFFfee2e2)),
                headingRowHeight: 40,
                dataRowMinHeight: 40,
                columnSpacing: 14,
                horizontalMargin: 12,
                columns: [
                  DataColumn(label: Text('KG/M', style: hStyle)),
                  DataColumn(label: Text('Qty', style: hStyle)),
                  DataColumn(label: Text('Spacing', style: hStyle)),
                  DataColumn(label: Text('Span', style: hStyle)),
                  DataColumn(label: Text('Length', style: hStyle)),
                  DataColumn(label: Text('Total LM', style: hStyle)),
                  DataColumn(label: Text(r'$/M', style: hStyle)),
                  DataColumn(label: Text('Wt. (Kgs)', style: hStyle)),
                  DataColumn(label: Text('Supply \$', style: hStyle)),
                  DataColumn(label: Text('Install', style: hStyle)),
                  DataColumn(
                    label: Text(
                      'TOTAL COST \$',
                      style: hStyle.copyWith(fontSize: 12),
                    ),
                  ),
                ],
                rows: [
                  DataRow(
                    cells: [
                      DataCell(Text(gtKgM.toStringAsFixed(3), style: vStyle)),
                      DataCell(Text(gtQty.toStringAsFixed(0), style: vStyle)),
                      DataCell(
                        Text(gtSpacing.toStringAsFixed(2), style: vStyle),
                      ),
                      DataCell(Text(gtSpan.toStringAsFixed(2), style: vStyle)),
                      DataCell(
                        Text(gtLength.toStringAsFixed(2), style: vStyle),
                      ),
                      DataCell(
                        Text(gtTotalLM.toStringAsFixed(1), style: vStyle),
                      ),
                      DataCell(
                        Text(gtDollarPerM.toStringAsFixed(2), style: vStyle),
                      ),
                      DataCell(
                        Text(gtWeightKg.toStringAsFixed(1), style: vStyle),
                      ),
                      DataCell(
                        Text(
                          '\$${gtSupplyCost.toStringAsFixed(0)}',
                          style: vStyle,
                        ),
                      ),
                      DataCell(
                        Text(gtInstallRate.toStringAsFixed(2), style: vStyle),
                      ),
                      DataCell(
                        Text(
                          '\$${gtTotalCost.toStringAsFixed(0)}',
                          style: costStyle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteRow(
    BuildContext context,
    WidgetRef ref,
    PurlinRow row,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Row'),
        content: const Text('Are you sure you want to delete this row?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref
            .read(purlinRowRepositoryProvider)
            .deleteRow(
              projectKey: row.projectKey,
              entryId: row.entryId,
              rowId: row.id,
              userUid: 'current',
            );

        // Get project name for logging
        final projectsAsync = ref.read(watchProjectsProvider);
        String? projectName;
        await projectsAsync.whenData((projects) {
          final project = projects.cast().firstWhere(
            (p) => p?.projectKey == row.projectKey,
            orElse: () => null,
          );
          projectName = project?.name;
        });

        // Log activity
        await ref
            .read(activityLogControllerProvider.notifier)
            .logAction(
              action: ActivityAction.purlinsDeleted,
              description:
                  'Deleted purlin row from project ${projectName ?? row.projectKey}',
              projectKey: row.projectKey,
              projectName: projectName,
              status: 'Success',
            );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Row deleted successfully'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting row: $e'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }

  Future<void> _showEditBuildingLabelDialog(
    BuildContext context,
    WidgetRef ref,
    String currentLabel,
    List<PurlinRow> rowsInBuilding,
  ) async {
    // Only edit the label part (e.g., "A", "B", "Shed1"), not "Building X Calculations"
    final controller = TextEditingController(text: currentLabel);

    try {
      final newLabel = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.edit, color: AppColors.primaryBlue),
              SizedBox(width: 12),
              Text('Edit Building Label'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update the building label for ${rowsInBuilding.length} rows',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Building Label',
                    hintText: 'e.g., A, B, Shed1, Main Building',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.label),
                    suffixText: ' Calculations',
                    isDense: true,
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primaryBlue.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: AppColors.primaryBlue,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Enter only the building label. Display will be: "Building [label] Calculations"',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                final trimmed = controller.text.trim();
                if (trimmed.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Building label cannot be empty'),
                      backgroundColor: AppColors.warning,
                    ),
                  );
                  return;
                }
                Navigator.of(context).pop(trimmed);
              },
              icon: Icon(Icons.save, size: 18),
              label: Text('Update'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );

      if (newLabel != null && newLabel != currentLabel) {
        try {
          // Update all rows in this building with the new label
          for (final row in rowsInBuilding) {
            final updatedRow = row.copyWith(
              buildingLabel: newLabel,
              updatedAt: DateTime.now(),
            );

            await ref
                .read(purlinRowRepositoryProvider)
                .updateRow(before: row, after: updatedRow, userUid: 'current');
          }

          // Invalidate the provider to trigger UI refresh
          ref.invalidate(purlinRowsProvider(rowsInBuilding.first.projectKey));

          // Get project name for logging
          final projectsAsync = ref.read(watchProjectsProvider);
          String? projectName;
          if (rowsInBuilding.isNotEmpty) {
            await projectsAsync.whenData((projects) {
              final project = projects.cast().firstWhere(
                (p) => p?.projectKey == rowsInBuilding.first.projectKey,
                orElse: () => null,
              );
              projectName = project?.name;
            });

            // Log activity
            await ref
                .read(activityLogControllerProvider.notifier)
                .logAction(
                  action: ActivityAction.purlinsEdited,
                  description:
                      'Changed building label from "$currentLabel" to "$newLabel" (${rowsInBuilding.length} rows) in project ${projectName ?? rowsInBuilding.first.projectKey}',
                  projectKey: rowsInBuilding.first.projectKey,
                  projectName: projectName,
                  changes: {
                    'oldLabel': currentLabel,
                    'newLabel': newLabel,
                    'rowCount': rowsInBuilding.length,
                  },
                  status: 'Success',
                );
          }

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Building label updated: "$currentLabel" → "$newLabel"',
                ),
                backgroundColor: AppColors.success,
                duration: Duration(seconds: 3),
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error updating building label: $e'),
                backgroundColor: AppColors.danger,
              ),
            );
          }
        }
      }
    } finally {
      // Always dispose the controller when done
      controller.dispose();
    }
  }
}
