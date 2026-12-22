import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../core/providers/activity_log_provider.dart';
import '../../../../core/providers/project_summary_provider.dart';
import '../../../../core/utils/project_size_sync.dart';
import '../../../../data/models/activity_log.dart';
import '../../../../data/models/project.dart';
import '../../../../domain/steel/steel_calculator.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_section.dart';
import '../../../../domain/steel/steel_rates.dart';
import 'saved_steel_row.dart';

class SavedEntriesCard extends ConsumerStatefulWidget {
  final String projectKey;

  const SavedEntriesCard({super.key, required this.projectKey});

  @override
  ConsumerState<SavedEntriesCard> createState() => _SavedEntriesCardState();
}

class _SavedEntriesCardState extends ConsumerState<SavedEntriesCard> {
  @override
  Widget build(BuildContext context) {
    final rowsAsync = ref.watch(steelRowsProvider(widget.projectKey));
    final projectsAsync = ref.watch(watchProjectsProvider);
    final sectionsAsync = ref.watch(steelSectionsProvider);
    final ratesAsync = ref.watch(steelRatesProvider(widget.projectKey));
    final summary = ref
        .watch(
          projectSummaryProvider(
            ProjectSummaryParams(projectKey: widget.projectKey),
          ),
        )
        .valueOrNull;

    return projectsAsync.when(
      data: (projects) {
        final project = projects.cast<Project?>().firstWhere(
          (p) => p?.projectKey == widget.projectKey,
          orElse: () => null,
        );

        Map<String, double>? projectRates;
        if (project != null) {
          projectRates = {
            if (project.massIncludingWMultiplier != null)
              'massIncludingW': project.massIncludingWMultiplier!,
            if (project.processingRate != null)
              'processing': project.processingRate!,
            if (project.totalHrsMultiplier != null)
              'totalHrs': project.totalHrsMultiplier!,
            if (project.fabricationComplexity != null)
              'fabricationComplexity': project.fabricationComplexity!,
            if (project.indirectCostRate != null)
              'indirect': project.indirectCostRate!,
            if (project.installationCostRate != null)
              'installationCost': project.installationCostRate!,
          };
        }
        if (summary != null) {
          projectRates = {
            ...?projectRates,
            'processing': summary.matrixRates['processingCost'] ?? 0,
            'indirect': summary.matrixRates['indirectCost'] ?? 0,
            'fabricationRate': summary.matrixRates['fabricationCost'] ?? 0,
            'hrsRate': summary.matrixRates['hrsRate'] ?? 0,
            'zpRate': summary.matrixRates['zp'] ?? 0,
            'hdgRate': summary.matrixRates['hdg'] ?? 0,
            'threeCoatRate': summary.matrixRates['threeCoat'] ?? 0,
            'fireRatingRate': summary.matrixRates['fireRating'] ?? 0,
            'installationCost': summary.matrixRates['installationCost'] ?? 0,
            'installationMarginRate':
                summary.matrixRates['installationMargins'] ?? 0,
            'overallProfitMarginRate':
                summary.matrixRates['overallProfitMargins'] ?? 0,
          };
        }

        return rowsAsync.when(
          data: (rows) => sectionsAsync.when(
            data: (sections) => ratesAsync.when(
              data: (rates) =>
                  _buildCard(context, rows, sections, rates, projectRates),
              loading: () => _buildEmptyState(context),
              error: (_, __) => _buildEmptyState(context),
            ),
            loading: () => _buildEmptyState(context),
            error: (_, __) => _buildEmptyState(context),
          ),
          loading: () => _buildEmptyState(context),
          error: (err, st) => _buildErrorState(context, err, ref),
        );
      },
      loading: () => _buildEmptyState(context),
      error: (err, st) => _buildErrorState(context, err, ref),
    );
  }

  Widget _buildCard(
    BuildContext context,
    List rows,
    List<SteelSection> sections,
    SteelRates rates,
    Map<String, double>? projectRates,
  ) {
    final savedRows = rows.where((r) => r.entryId != 'unsaved').toList();

    // Group rows by building
    final Map<String, List> buildingGroups = {};
    for (final row in savedRows) {
      final building = row.buildingLabel ?? 'A';
      if (!buildingGroups.containsKey(building)) {
        buildingGroups[building] = [];
      }
      buildingGroups[building]!.add(row);
    }

    // Sort buildings alphabetically
    final sortedBuildings = buildingGroups.keys.toList()..sort();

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
              style: Theme.of(context).textTheme.displaySmall,
            ),
            SizedBox(height: AppTheme.spacing16),
            if (savedRows.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: AppTheme.spacing24),
                child: Center(
                  child: Text(
                    'No saved entries.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  // Building-wise tables
                  ...sortedBuildings.map((building) {
                    final buildingRows = buildingGroups[building]!;
                    return Padding(
                      padding: EdgeInsets.only(bottom: AppTheme.spacing24),
                      child: _buildBuildingTable(
                        context,
                        building,
                        buildingRows,
                        sections,
                        rates,
                        projectRates,
                      ),
                    );
                  }),
                  // Grand Total Table
                  _buildGrandTotalTable(
                    context,
                    savedRows,
                    sections,
                    rates,
                    projectRates,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableHeader(BuildContext context) {
    final headerStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w600,
      fontSize: 9,
      color: Colors.white,
    );

    // Column headers - compact version with slightly increased widths
    final headers = [
      ('Sr#', 40.0),
      ('Member\nID', 75.0),
      ('Drg\nNo', 60.0),
      ('Steel\nSection', 95.0),
      ('Treat', 65.0),
      ('QTY', 50.0),
      ('Unit\nLen', 55.0),
      // Calculated fields
      ('Mat\nType', 55.0),
      ('λ\nLen', 55.0),
      ('Kg/m', 55.0),
      ('Area/m', 60.0),
      ('Mass\n(T)', 60.0),
      ('Surf\nArea', 60.0),
      ('Mass\nIncl W', 65.0),
      ('S.AREA/\nW/CONN', 55.0),
      ('Mat\nCost', 65.0),
      ('Bolt\nCost', 55.0),
      ('Process', 65.0),
      ('Man\nHrs', 50.0),
      ('Feb/\nCost', 65.0),
      ('Rolling /\nPrecambering', 65.0),
      ('Coat1', 60.0),
      ('Coat2', 60.0),
      ('Coat3', 60.0),
      ('Galv', 55.0),
      ('Indirect', 65.0),
      ('Del\nLoad', 60.0),
      ('Cost', 60.0),
      ('Comments', 90.0),
      ('Actions', 60.0),
    ];

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xFF1e3a8a), // Dark blue header
        border: Border(
          bottom: BorderSide(color: const Color(0xFF1e40af), width: 2),
        ),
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

  Future<void> _handleDelete(BuildContext context, dynamic row) async {
    // Confirm delete
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Entry'),
        content: const Text('Are you sure you want to delete this entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Get project name for logging
    final projectsAsync = ref.read(watchProjectsProvider);
    String? projectName;
    await projectsAsync.whenData((projects) {
      final project = projects.cast<Project?>().firstWhere(
        (p) => p?.projectKey == widget.projectKey,
        orElse: () => null,
      );
      projectName = project?.name;
    });

    try {
      await ref
          .read(steelRepositoryProvider)
          .deleteRow(
            projectKey: widget.projectKey,
            entryId: row.entryId,
            rowId: row.id,
            userUid: 'current',
          );
      await syncProjectSizeFromSteelRows(
        ref,
        projectKey: widget.projectKey,
        userUid: 'current',
      );

      // Log successful deletion
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.steelTonnageDeleted,
            description:
                'Deleted steel tonnage row from project ${projectName ?? widget.projectKey}',
            projectKey: widget.projectKey,
            projectName: projectName,
            status: 'Success',
          );
    } catch (e) {
      // Log failed deletion
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.steelTonnageDeleted,
            description:
                'Failed to delete steel tonnage row from project ${projectName ?? widget.projectKey}: $e',
            projectKey: widget.projectKey,
            projectName: projectName,
            status: 'Failed',
          );

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting row: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Widget _buildEmptyState(BuildContext context) {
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
              style: Theme.of(context).textTheme.displaySmall,
            ),
            SizedBox(height: AppTheme.spacing24),
            Center(
              child: Text(
                'No saved entries.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object error, WidgetRef ref) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Column(
          children: [
            Text(
              'Error loading entries',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
            ),
            SizedBox(height: AppTheme.spacing8),
            Text(
              error.toString(),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: AppTheme.spacing16),
            ElevatedButton(
              onPressed: () {
                ref.invalidate(steelRowsProvider(widget.projectKey));
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuildingTable(
    BuildContext context,
    String building,
    List buildingRows,
    List<SteelSection> sections,
    SteelRates rates,
    Map<String, double>? projectRates,
  ) {
    return Column(
      children: [
        // Blue banner matching grand total style with edit button
        Container(
          padding: EdgeInsets.symmetric(
            vertical: AppTheme.spacing12,
            horizontal: 16,
          ),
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
                '🏗  Building $building Calculations',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 1.0,
                ),
              ),
              SizedBox(width: 12),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showEditBuildingLabelDialog(
                    context,
                    building,
                    buildingRows,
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
        SizedBox(height: AppTheme.spacing8),
        // Excel-style horizontal scrollable table
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF33404c)
                  : const Color(0xFFe5e7eb),
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusInput),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                _buildTableHeader(context),
                // Data rows for this building with row numbers
                ...buildingRows.asMap().entries.map((entry) {
                  final index = entry.key;
                  final row = entry.value;
                  final rowNumber = index + 1; // 1-based row number
                  return SavedSteelRow(
                    key: ValueKey(row.id),
                    row: row,
                    index: index,
                    rowNumber: rowNumber,
                    projectKey: widget.projectKey,
                    projectRates: projectRates,
                    onUpdate: (updatedRow) async {
                      // Update logic here
                      final projectsAsync = ref.read(watchProjectsProvider);
                      String? projectName;
                      projectsAsync.whenData((projects) {
                        final project = projects.cast<Project?>().firstWhere(
                          (p) => p?.projectKey == widget.projectKey,
                          orElse: () => null,
                        );
                        projectName = project?.name;
                      });

                      final changes = <String, dynamic>{};
                      row.inputs.forEach((key, oldValue) {
                        final newValue = updatedRow.inputs[key];
                        if (oldValue != newValue) {
                          changes[key] = {
                            'before': oldValue,
                            'after': newValue,
                          };
                        }
                      });

                      try {
                        await ref
                            .read(steelRepositoryProvider)
                            .updateRow(
                              before: row,
                              after: updatedRow,
                              userUid: 'current',
                            );
                        await syncProjectSizeFromSteelRows(
                          ref,
                          projectKey: widget.projectKey,
                          userUid: 'current',
                        );

                        ref
                            .read(activityLogControllerProvider.notifier)
                            .logAction(
                              action: ActivityAction.steelTonnageEdited,
                              description:
                                  'Edited steel tonnage row in project ${projectName ?? widget.projectKey}',
                              projectKey: widget.projectKey,
                              projectName: projectName,
                              changes: changes,
                              status: 'Success',
                            );
                      } catch (e) {
                        ref
                            .read(activityLogControllerProvider.notifier)
                            .logAction(
                              action: ActivityAction.steelTonnageEdited,
                              description:
                                  'Failed to edit steel tonnage row in project ${projectName ?? widget.projectKey}: $e',
                              projectKey: widget.projectKey,
                              projectName: projectName,
                              status: 'Failed',
                            );

                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error updating row: $e'),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    },
                    onDelete: () => _handleDelete(context, row),
                  );
                }),
                // TOTAL ROW for this building
                _buildTotalRow(
                  context,
                  buildingRows,
                  sections,
                  rates,
                  projectRates,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTotalRow(
    BuildContext context,
    List rows,
    List<SteelSection> sections,
    SteelRates rates,
    Map<String, double>? projectRates,
  ) {
    // Accumulate by recalculating each row live (same as SavedSteelRow)
    double tSLen = 0, tKgM = 0, tAreaM = 0, tMass = 0;
    double tSurfArea = 0, tMassInclW = 0, tLM = 0;
    double tMatCost = 0, tBolts = 0, tProcess = 0, tHrs = 0;
    double tFabric = 0, tRolling = 0, tCoat1 = 0, tCoat2 = 0, tCoat3 = 0;
    double tGalv = 0, tIndirect = 0, tCost = 0;

    for (final row in rows) {
      final sectionName = (row as SteelRow).inputs[SteelRow.steelSection] ?? '';
      final section = sections.cast<SteelSection?>().firstWhere(
        (s) => s?.designation == sectionName,
        orElse: () => null,
      );
      final c = SteelCalculator.calculate(
        inputs: row.inputs,
        section: section,
        rates: rates,
        projectRates: projectRates,
      );
      if (c.sLength is num) tSLen += (c.sLength as num).toDouble();
      if (c.kgPerM is num) tKgM += (c.kgPerM as num).toDouble();
      if (c.areaPerM is num) tAreaM += (c.areaPerM as num).toDouble();
      if (c.mass is num) tMass += (c.mass as num).toDouble();
      if (c.surfaceArea is num) tSurfArea += (c.surfaceArea as num).toDouble();
      if (c.massIncW is num) tMassInclW += (c.massIncW as num).toDouble();
      if (c.lm is num) tLM += (c.lm as num).toDouble();
      if (c.materialCostTotal is num)
        tMatCost += (c.materialCostTotal as num).toDouble();
      if (c.boltsCost is num) tBolts += (c.boltsCost as num).toDouble();
      if (c.processingCost is num)
        tProcess += (c.processingCost as num).toDouble();
      if (c.totalHours is num) tHrs += (c.totalHours as num).toDouble();
      if (c.fabricationCost is num)
        tFabric += (c.fabricationCost as num).toDouble();
      if (c.rollingCost is num) tRolling += (c.rollingCost as num).toDouble();
      if (c.coat1 is num) tCoat1 += (c.coat1 as num).toDouble();
      if (c.coat2 is num) tCoat2 += (c.coat2 as num).toDouble();
      if (c.coat3 is num) tCoat3 += (c.coat3 as num).toDouble();
      if (c.galv is num) tGalv += (c.galv as num).toDouble();
      if (c.indirectCosts is num)
        tIndirect += (c.indirectCosts as num).toDouble();
      if (c.costTotal is num) tCost += (c.costTotal as num).toDouble();
    }
    final tDelLoad = rates.loadSize > 0
        ? (tMassInclW / rates.loadSize).ceilToDouble()
        : 0.0;

    final ts = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );
    // merged label width = Sr#(40)+MemberID(75)+DrgNo(60)+Section(95)+Treat(65)+QTY(50)+UnitLen(55)+MatType(55) = 495
    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: const Color(0xFFef4444),
        border: Border(
          top: BorderSide(color: const Color(0xFFdc2626), width: 2),
        ),
      ),
      child: Row(
        children: [
          _buildTotalCell('TOTAL', 495.0, ts),
          _buildTotalCell(tSLen.toStringAsFixed(2), 55.0, ts),
          _buildTotalCell(tKgM.toStringAsFixed(2), 55.0, ts),
          _buildTotalCell(tAreaM.toStringAsFixed(2), 60.0, ts),
          _buildTotalCell(tMass.toStringAsFixed(2), 60.0, ts),
          _buildTotalCell(tSurfArea.toStringAsFixed(2), 60.0, ts),
          _buildTotalCell(tMassInclW.toStringAsFixed(2), 65.0, ts),
          _buildTotalCell(tLM.toStringAsFixed(2), 55.0, ts),
          _buildTotalCell('\$${tMatCost.toStringAsFixed(0)}', 65.0, ts),
          _buildTotalCell('\$${tBolts.toStringAsFixed(0)}', 55.0, ts),
          _buildTotalCell('\$${tProcess.toStringAsFixed(0)}', 65.0, ts),
          _buildTotalCell(tHrs.toStringAsFixed(2), 50.0, ts),
          _buildTotalCell('\$${tFabric.toStringAsFixed(0)}', 65.0, ts),
          _buildTotalCell('\$${tRolling.toStringAsFixed(0)}', 65.0, ts),
          _buildTotalCell('\$${tCoat1.toStringAsFixed(0)}', 60.0, ts),
          _buildTotalCell('\$${tCoat2.toStringAsFixed(0)}', 60.0, ts),
          _buildTotalCell('\$${tCoat3.toStringAsFixed(0)}', 60.0, ts),
          _buildTotalCell('\$${tGalv.toStringAsFixed(0)}', 55.0, ts),
          _buildTotalCell('\$${tIndirect.toStringAsFixed(0)}', 65.0, ts),
          _buildTotalCell(tDelLoad.toStringAsFixed(0), 60.0, ts),
          _buildTotalCell('\$${tCost.toStringAsFixed(0)}', 60.0, ts),
          _buildTotalCell('', 90.0, ts), // Comments
          _buildTotalCell('', 60.0, ts), // Actions
        ],
      ),
    );
  }

  Widget _buildTotalCell(String text, double width, TextStyle style) {
    return Container(
      width: width,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: const Color(0xFFdc2626).withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Text(
        text,
        style: style,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildGrandTotalTable(
    BuildContext context,
    List allRows,
    List<SteelSection> sections,
    SteelRates rates,
    Map<String, double>? projectRates,
  ) {
    // Recalculate every row live (same as SavedSteelRow + _buildTotalRow)
    double gtSLen = 0, gtKgM = 0, gtAreaM = 0, gtMass = 0;
    double gtSurfArea = 0, gtMassInclW = 0, gtLM = 0;
    double gtMatCost = 0, gtBolts = 0, gtProcess = 0, gtHrs = 0;
    double gtFabric = 0, gtRolling = 0, gtCoat1 = 0, gtCoat2 = 0, gtCoat3 = 0;
    double gtGalv = 0, gtIndirect = 0, gtCost = 0;

    for (final row in allRows) {
      final sectionName = (row as SteelRow).inputs[SteelRow.steelSection] ?? '';
      final section = sections.cast<SteelSection?>().firstWhere(
        (s) => s?.designation == sectionName,
        orElse: () => null,
      );
      final c = SteelCalculator.calculate(
        inputs: row.inputs,
        section: section,
        rates: rates,
        projectRates: projectRates,
      );
      if (c.sLength is num) gtSLen += (c.sLength as num).toDouble();
      if (c.kgPerM is num) gtKgM += (c.kgPerM as num).toDouble();
      if (c.areaPerM is num) gtAreaM += (c.areaPerM as num).toDouble();
      if (c.mass is num) gtMass += (c.mass as num).toDouble();
      if (c.surfaceArea is num) gtSurfArea += (c.surfaceArea as num).toDouble();
      if (c.massIncW is num) gtMassInclW += (c.massIncW as num).toDouble();
      if (c.lm is num) gtLM += (c.lm as num).toDouble();
      if (c.materialCostTotal is num)
        gtMatCost += (c.materialCostTotal as num).toDouble();
      if (c.boltsCost is num) gtBolts += (c.boltsCost as num).toDouble();
      if (c.processingCost is num)
        gtProcess += (c.processingCost as num).toDouble();
      if (c.totalHours is num) gtHrs += (c.totalHours as num).toDouble();
      if (c.fabricationCost is num)
        gtFabric += (c.fabricationCost as num).toDouble();
      if (c.rollingCost is num) gtRolling += (c.rollingCost as num).toDouble();
      if (c.coat1 is num) gtCoat1 += (c.coat1 as num).toDouble();
      if (c.coat2 is num) gtCoat2 += (c.coat2 as num).toDouble();
      if (c.coat3 is num) gtCoat3 += (c.coat3 as num).toDouble();
      if (c.galv is num) gtGalv += (c.galv as num).toDouble();
      if (c.indirectCosts is num)
        gtIndirect += (c.indirectCosts as num).toDouble();
      if (c.costTotal is num) gtCost += (c.costTotal as num).toDouble();
    }
    final gtDelLoad = rates.loadSize > 0
        ? (gtMassInclW / rates.loadSize).ceilToDouble()
        : 0.0;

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
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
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
                  DataColumn(label: Text('λ Length', style: hStyle)),
                  DataColumn(label: Text('Kg/m', style: hStyle)),
                  DataColumn(label: Text('Area/m', style: hStyle)),
                  DataColumn(label: Text('Mass (T)', style: hStyle)),
                  DataColumn(label: Text('Surface Area', style: hStyle)),
                  DataColumn(label: Text('Mass Incl W', style: hStyle)),
                  DataColumn(label: Text('S.AREA/W/CONN', style: hStyle)),
                  DataColumn(label: Text('Material Cost', style: hStyle)),
                  DataColumn(label: Text('Bolt Cost', style: hStyle)),
                  DataColumn(label: Text('Processing', style: hStyle)),
                  DataColumn(label: Text('Man Hours', style: hStyle)),
                  DataColumn(label: Text('Feb/Cost', style: hStyle)),
                  DataColumn(
                    label: Text('Rolling/Precambering', style: hStyle),
                  ),
                  DataColumn(label: Text('1 Coat', style: hStyle)),
                  DataColumn(label: Text('2 Coat', style: hStyle)),
                  DataColumn(label: Text('3 Coat', style: hStyle)),
                  DataColumn(label: Text('Galv', style: hStyle)),
                  DataColumn(label: Text('Indirect', style: hStyle)),
                  DataColumn(label: Text('Del. Load', style: hStyle)),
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
                      DataCell(Text(gtSLen.toStringAsFixed(2), style: vStyle)),
                      DataCell(Text(gtKgM.toStringAsFixed(2), style: vStyle)),
                      DataCell(Text(gtAreaM.toStringAsFixed(2), style: vStyle)),
                      DataCell(Text(gtMass.toStringAsFixed(2), style: vStyle)),
                      DataCell(
                        Text(gtSurfArea.toStringAsFixed(2), style: vStyle),
                      ),
                      DataCell(
                        Text(gtMassInclW.toStringAsFixed(2), style: vStyle),
                      ),
                      DataCell(Text(gtLM.toStringAsFixed(2), style: vStyle)),
                      DataCell(
                        Text(
                          '\$${gtMatCost.toStringAsFixed(0)}',
                          style: vStyle,
                        ),
                      ),
                      DataCell(
                        Text('\$${gtBolts.toStringAsFixed(0)}', style: vStyle),
                      ),
                      DataCell(
                        Text(
                          '\$${gtProcess.toStringAsFixed(0)}',
                          style: vStyle,
                        ),
                      ),
                      DataCell(Text(gtHrs.toStringAsFixed(2), style: vStyle)),
                      DataCell(
                        Text('\$${gtFabric.toStringAsFixed(0)}', style: vStyle),
                      ),
                      DataCell(
                        Text(
                          '\$${gtRolling.toStringAsFixed(0)}',
                          style: vStyle,
                        ),
                      ),
                      DataCell(
                        Text('\$${gtCoat1.toStringAsFixed(0)}', style: vStyle),
                      ),
                      DataCell(
                        Text('\$${gtCoat2.toStringAsFixed(0)}', style: vStyle),
                      ),
                      DataCell(
                        Text('\$${gtCoat3.toStringAsFixed(0)}', style: vStyle),
                      ),
                      DataCell(
                        Text('\$${gtGalv.toStringAsFixed(0)}', style: vStyle),
                      ),
                      DataCell(
                        Text(
                          '\$${gtIndirect.toStringAsFixed(0)}',
                          style: vStyle,
                        ),
                      ),
                      DataCell(
                        Text(gtDelLoad.toStringAsFixed(0), style: vStyle),
                      ),
                      DataCell(
                        Text(
                          '\$${gtCost.toStringAsFixed(0)}',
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

  Future<void> _showEditBuildingLabelDialog(
    BuildContext context,
    String currentLabel,
    List buildingRows,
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
                  'Update the building label for ${buildingRows.length} rows',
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
          for (final row in buildingRows) {
            final updatedRow = row.copyWith(
              buildingLabel: newLabel,
              updatedAt: DateTime.now(),
            );

            await ref
                .read(steelRepositoryProvider)
                .updateRow(before: row, after: updatedRow, userUid: 'current');
          }

          // Invalidate the provider to trigger UI refresh
          ref.invalidate(steelRowsProvider(widget.projectKey));

          // Get project name for logging
          final projectsAsync = ref.read(watchProjectsProvider);
          String? projectName;
          if (buildingRows.isNotEmpty) {
            await projectsAsync.whenData((projects) {
              final project = projects.cast<Project?>().firstWhere(
                (p) => p?.projectKey == widget.projectKey,
                orElse: () => null,
              );
              projectName = project?.name;
            });

            // Log activity
            await ref
                .read(activityLogControllerProvider.notifier)
                .logAction(
                  action: ActivityAction.steelTonnageEdited,
                  description:
                      'Changed building label from "$currentLabel" to "$newLabel" (${buildingRows.length} rows) in project ${projectName ?? widget.projectKey}',
                  projectKey: widget.projectKey,
                  projectName: projectName,
                  changes: {
                    'oldLabel': currentLabel,
                    'newLabel': newLabel,
                    'rowCount': buildingRows.length,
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
