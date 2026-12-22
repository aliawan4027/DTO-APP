import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart' as file_picker;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../core/providers/cost_matrix_provider.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_section.dart';
import '../../../../domain/steel/steel_calculator.dart';
import '../../../../domain/steel/steel_rates.dart';
import '../../../../data/models/project.dart';

class ExportExcelButton extends ConsumerWidget {
  final String projectFilter;
  final String searchQuery;
  final String revFilter;

  const ExportExcelButton({
    super.key,
    required this.projectFilter,
    required this.searchQuery,
    required this.revFilter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton.icon(
      onPressed: () => _exportToExcel(context, ref),
      icon: const Icon(Icons.download),
      label: const Text('Export Excel'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
    );
  }

  Future<void> _exportToExcel(BuildContext context, WidgetRef ref) async {
    try {
      // Get all data
      final rows = ref.read(steelRowsProvider('')).value ?? <SteelRow>[];
      final projectsData = ref.read(watchProjectsProvider).value;
      if (projectsData == null) {
        throw Exception('Projects data not loaded');
      }
      final projects = projectsData as List;
      final sections = ref.read(steelSectionsProvider).value ?? [];
      final costMatrix = ref.read(costMatrixProvider).valueOrNull;

      // Build project map
      final projectMap = <String, Project>{};
      for (final p in projects) {
        projectMap[p.projectKey] = p as Project;
      }

      final rowsByProject = <String, List<SteelRow>>{};
      for (final row in rows) {
        rowsByProject.putIfAbsent(row.projectKey, () => []).add(row);
      }
      final projectRatesByProject = <String, Map<String, double>>{};
      for (final entry in projectMap.entries) {
        final project = entry.value;
        final projectRows = rowsByProject[entry.key] ?? const <SteelRow>[];
        final rates =
            ref.read(steelRatesProvider(entry.key)).value ?? SteelRates();
        var projectMass = 0.0;
        for (final row in projectRows) {
          final section = sections.findByDesignation(
            row.inputs[SteelRow.steelSection],
          );
          final calculated = SteelCalculator.calculate(
            inputs: row.inputs,
            section: section,
            rates: rates,
          );
          if (calculated.mass is num) {
            projectMass += (calculated.mass as num).toDouble();
          }
        }

        final projectRates = <String, double>{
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
        if (costMatrix != null) {
          final band = costMatrix.bandFor(projectMass);
          projectRates.addAll({
            'processing': band.rate('processingCost'),
            'indirect': band.rate('indirectCost'),
            'zpRate': band.rate('zp'),
            'threeCoatRate': band.rate('threeCoat'),
            'fireRatingRate': band.rate('fireRating'),
            'installationCost': band.rate('installationCost'),
          });
        }
        projectRatesByProject[entry.key] = projectRates;
      }

      // Filter rows based on UI filters
      var filteredRows = rows;

      if (projectFilter != 'All Projects') {
        filteredRows = filteredRows
            .where((r) => r.projectKey == projectFilter)
            .toList();
      }

      if (searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        filteredRows = filteredRows.where((r) {
          return r.inputs[SteelRow.memberId]?.toLowerCase().contains(query) ==
                  true ||
              r.inputs[SteelRow.drgNo]?.toLowerCase().contains(query) == true ||
              r.inputs[SteelRow.steelSection]?.toLowerCase().contains(query) ==
                  true ||
              r.inputs[SteelRow.comments]?.toLowerCase().contains(query) ==
                  true ||
              r.inputs[SteelRow.qty]?.contains(query) == true ||
              r.projectKey.toLowerCase().contains(query);
        }).toList();
      }

      if (revFilter != 'All Rev') {
        filteredRows = filteredRows
            .where((r) => r.drawingRev == revFilter)
            .toList();
      }

      // Create Excel workbook
      final excel = Excel.createExcel();
      final sheet = excel['Steel Tonnage'];

      // Header row styling
      final headerStyle = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#1C75BC'),
        fontColorHex: ExcelColor.white,
        bold: true,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );

      // Define columns
      final headers = [
        'Project ID',
        'Project Name',
        'Status',
        'Entry ID',
        'Row No.',
        // Input fields
        'Member ID',
        'Drg No.',
        'Rev',
        'Steel Section & Size',
        'Type of Surface Treatment',
        'QTY',
        'Unit Length',
        'Unit Width',
        'Grout',
        'HD Bolts',
        'Chemset',
        'Turnbuckle',
        'No. of Plates',
        'LM Welds',
        'h/mem',
        'Rolling/Camber',
        'Comments',
        'Remark',
        // Calculated fields (23 fields)
        'Mat Type',
        'λ Length',
        'Kg/m',
        'Area/m',
        'Mass (T)',
        'Surface Area',
        'Mass (T) Incl W',
        'S. Area (Inc. W)',
        'S.AREA/W/CONN',
        'MATERIAL COST \$/ton',
        'MATERIAL COST Total',
        'Bolt Cost',
        'PROCESSING Cost',
        'Man Hours',
        'Feb/Cost',
        'Rolling/Precambering Cost',
        '1 COAT',
        '2 COAT',
        '3 COAT',
        'GALV',
        'In-Direct Costs',
        'Delivery Load',
        'Delivery',
        'Cost \$',
      ];

      // Write header row
      for (var i = 0; i < headers.length; i++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        );
        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      // Freeze header row (note: setFreeze is not available in excel package v4, skip this)
      // sheet.setFreezePanes(rowCount: 1, columnCount: 0);

      // Data rows
      var rowIndex = 1;
      for (final row in filteredRows) {
        final project = projectMap[row.projectKey];

        // Get rates for this project
        final rates =
            ref.read(steelRatesProvider(row.projectKey)).value ?? SteelRates();

        // Calculate values for this row
        final section = sections.findByDesignation(
          row.inputs[SteelRow.steelSection],
        );

        final calculated = SteelCalculator.calculate(
          inputs: row.inputs,
          section: section,
          rates: rates,
          projectRates: projectRatesByProject[row.projectKey],
        );

        // Determine status
        final status = _getStatusLabel(project?.status);

        // Get status tint color for row background
        final statusColor = _getStatusColorHex(project?.status);

        // Build row data
        final rowData = [
          project?.projectKey ?? '',
          project?.name ?? '',
          status,
          row.entryId,
          '${row.orderIndex + 1}',
          // Input fields
          row.inputs[SteelRow.memberId] ?? '',
          row.inputs[SteelRow.drgNo] ?? '',
          row.inputs[SteelRow.rev] ?? '',
          row.inputs[SteelRow.steelSection] ?? '',
          row.inputs[SteelRow.treatment] ?? '',
          _formatNumber(double.tryParse(row.inputs[SteelRow.qty] ?? '0')),
          _formatNumber(
            double.tryParse(row.inputs[SteelRow.unitLength] ?? '0'),
          ),
          _formatNumber(double.tryParse(row.inputs[SteelRow.unitWidth] ?? '0')),
          row.inputs[SteelRow.grout] ?? '',
          row.inputs[SteelRow.hdBolts] ?? '',
          row.inputs[SteelRow.chemset] ?? '',
          row.inputs[SteelRow.turnbuckle] ?? '',
          row.inputs[SteelRow.noOfPlates] ?? '',
          _formatNumber(double.tryParse(row.inputs[SteelRow.lmWelds] ?? '0')),
          _formatNumber(double.tryParse(row.inputs[SteelRow.hPerMem] ?? '0')),
          _formatNumber(
            double.tryParse(row.inputs[SteelRow.rollingCamber] ?? '0'),
          ),
          row.inputs[SteelRow.comments] ?? '',
          row.inputs[SteelRow.remark] ?? '',
          // Calculated fields (23)
          calculated.matType,
          _formatNumber(calculated.sLength),
          _formatNumber(calculated.kgPerM),
          _formatNumber(calculated.areaPerM),
          _formatNumber(calculated.mass),
          _formatNumber(calculated.surfaceArea),
          _formatNumber(calculated.massIncW),
          _formatNumber(calculated.surfaceAreaIncW),
          _formatNumber(calculated.lm),
          _formatCurrency(calculated.materialCostPerTon),
          _formatCurrency(calculated.materialCostTotal),
          _formatCurrency(calculated.boltsCost),
          _formatCurrency(calculated.processingCost),
          _formatNumber(calculated.totalHours),
          _formatCurrency(calculated.fabricationCost),
          _formatCurrency(calculated.rollingCost),
          _formatCurrency(calculated.coat1),
          _formatCurrency(calculated.coat2),
          _formatCurrency(calculated.coat3),
          _formatCurrency(calculated.galv),
          _formatCurrency(calculated.indirectCosts),
          _formatNumber(calculated.deliveryLoad),
          _formatCurrency(calculated.delivery),
          _formatCurrency(calculated.costTotal),
        ];

        // Row styling with status tint
        final rowStyle = CellStyle(backgroundColorHex: statusColor);

        // Write row data
        for (var i = 0; i < rowData.length; i++) {
          final cell = sheet.cell(
            CellIndex.indexByColumnRow(columnIndex: i, rowIndex: rowIndex),
          );
          cell.value = TextCellValue(rowData[i]);
          cell.cellStyle = rowStyle;
        }

        rowIndex++;
      }

      // Encode to bytes
      final fileBytes = excel.encode();
      if (fileBytes == null) {
        throw Exception('Failed to encode Excel file');
      }

      // Show save dialog
      final fileName =
          'steel-tonnage-details-${DateFormat('yyyy-MM-dd-HHmmss').format(DateTime.now())}.xlsx';

      // Try to use file_picker for save dialog, fallback to Documents
      String? outputPath;
      try {
        outputPath = await file_picker.FilePicker.platform.saveFile(
          dialogTitle: 'Save Excel File',
          fileName: fileName,
          type: file_picker.FileType.custom,
          allowedExtensions: ['xlsx'],
        );
      } catch (e) {
        // Fallback: save to Documents folder
        final directory = await getApplicationDocumentsDirectory();
        outputPath = '${directory.path}/$fileName';
      }

      if (outputPath == null) {
        // User cancelled
        return;
      }

      // Write file
      final file = File(outputPath);
      await file.writeAsBytes(fileBytes);

      // Show success message
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('File saved: $outputPath'),
          duration: const Duration(seconds: 3),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error exporting: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  String _formatNumber(dynamic value, {int decimals = 3}) {
    if (value == null || value.toString() == 'CHECK') return '-';
    if (value is String) {
      final num = double.tryParse(value);
      if (num == null) return '-';
      return num.toStringAsFixed(decimals);
    }
    if (value is double) {
      return value.toStringAsFixed(decimals);
    }
    return '-';
  }

  String _formatCurrency(dynamic value) {
    if (value == null || value.toString() == 'CHECK') return '-';
    if (value is String) {
      final num = double.tryParse(value);
      if (num == null) return '-';
      return '\$${num.toStringAsFixed(2)}';
    }
    if (value is double) {
      return '\$${value.toStringAsFixed(2)}';
    }
    return '-';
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

  ExcelColor _getStatusColorHex(ProjectStatus? status) {
    if (status == null) return ExcelColor.fromHexString('#F1F5F9');

    // 12% tint over white as per StatusTint
    switch (status) {
      case ProjectStatus.open:
        return ExcelColor.fromHexString('#F1F5F9'); // slate at 12%
      case ProjectStatus.rfq:
        return ExcelColor.fromHexString('#F3EDFE'); // violet at 12%
      case ProjectStatus.live:
        return ExcelColor.fromHexString('#EEF4FD'); // blue at 12%
      case ProjectStatus.postTenderRevision:
        return ExcelColor.fromHexString('#FDF3ED'); // orange at 12%
      case ProjectStatus.onHold:
        return ExcelColor.fromHexString('#ECFBFA'); // teal at 12%
      case ProjectStatus.successful:
        return ExcelColor.fromHexString('#EEFBF2'); // green at 12%
      case ProjectStatus.unsuccessful:
        return ExcelColor.fromHexString('#FDF7ED'); // amber at 12%
    }
  }
}

extension SteelSectionExt on List<SteelSection> {
  SteelSection? findByDesignation(String? designation) {
    if (designation == null || designation.isEmpty) return null;
    for (final section in this) {
      if (section.designation == designation) {
        return section;
      }
    }
    return null;
  }
}
