import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers/additional_item_providers.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cost_matrix_provider.dart';
import '../../../core/providers/extra_cost_providers.dart';
import '../../../core/providers/project_provider.dart';
import '../../../core/providers/purlin_providers.dart';
import '../../../core/providers/purlin_section_providers.dart'
    as purlin_section_admin;
import '../../../core/providers/repository_providers.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../../core/providers/steel_providers.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/page_heading.dart';
import '../../../core/widgets/sidebar_nav.dart';
import '../../../data/models/activity_log.dart';
import '../../../data/repositories/steel_repository.dart';
import '../../../domain/steel/cost_matrix.dart';
import '../../exports/data/saved_project_summary_loader.dart';
import '../../project_cost_summary/data/project_cost_summary_export.dart';

class _WorkbookSheetData {
  final String name;
  final String description;
  final List<String> headers;
  final List<List<Object?>> rows;

  const _WorkbookSheetData({
    required this.name,
    required this.description,
    required this.headers,
    required this.rows,
  });
}

const _steelRatesHeaderNames = [
  'Weld Allowance',
  'Bolts',
  'Processing',
  'Fabrication Hours',
  'Fabrication Rate',
  'Coat 1',
  'Coat 2',
  'Coat 3',
  'Galv Short',
  'Galv Long',
  'Indirect',
  'Load Size',
  'Delivery',
  'Painter Transport',
  'Installation',
  'Profit',
  'Waste',
  'Welding Test',
  'Welding Visits',
  'Touchup',
  'Handling',
  'Handling Per Tonne',
  'Cranage',
  'Storage',
  'Weld Rate',
  'Offshore Fabrication',
  'Manual Extra Components',
];

class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() =>
      _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _isChangingPassword = false;
  bool _isExporting = false;

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _message(String value, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: success ? AppColors.success : AppColors.danger,
      ),
    );
  }

  Future<void> _changePassword() async {
    if (_newPassword.text != _confirmPassword.text) {
      _message('New password and confirmation do not match.');
      return;
    }
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null || !user.isAdmin) {
      _message('Only an administrator can change the admin password.');
      return;
    }
    setState(() => _isChangingPassword = true);
    try {
      await ref
          .read(userRepositoryProvider)
          .changePassword(
            userId: user.id,
            currentPassword: _currentPassword.text,
            newPassword: _newPassword.text,
          );
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      if (mounted) _message('Administrator password updated.', success: true);
    } catch (error) {
      if (mounted) _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  Future<void> _exportAllData() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final projects = await ref.read(watchProjectsProvider.future);
      final steelRepository = ref.read(steelRepositoryProvider);
      final purlinRepository = ref.read(purlinRowRepositoryProvider);
      final additionalRepository = ref.read(
        additionalItemRowRepositoryProvider,
      );
      final extraRepository = ref.read(extraCostRowRepositoryProvider);
      final allSteel = <List<Object?>>[];
      final allPurlins = <List<Object?>>[];
      final allAdditional = <List<Object?>>[];
      final allExtras = <List<Object?>>[];
      final allProjectRates = <List<Object?>>[];
      final allComments = <List<Object?>>[];
      final allRevisions = <List<Object?>>[];
      final allRevisionSnapshots = <List<Object?>>[];
      final allProjectFiles = <List<Object?>>[];
      final allCostSummaries = <List<Object?>>[];

      for (final project in projects) {
        final key = project.projectKey;
        if (key == null) continue;
        final summary = (await loadSavedProjectSummary(ref, key)).tenderSummary;
        if (summary == null) {
          throw StateError(
            'Project Cost Summary unavailable for ${project.id}.',
          );
        }
        allCostSummaries.addAll(
          ProjectCostSummaryExport.exportRows(project, summary),
        );
        final rates = await ref.read(steelRatesProvider(key).future);
        allProjectRates.add([
          project.id,
          project.name,
          ...rates.toMap().values,
        ]);
        SteelPageCursor? cursor;
        var hasMoreSteel = true;
        while (hasMoreSteel) {
          final steelPage = await steelRepository.pageRows(
            projectKey: key,
            cursor: cursor,
            limit: 1000,
          );
          for (final row in steelPage.rows) {
            allSteel.add([
              project.id,
              project.name,
              row.buildingLabel ?? '',
              row.entryId,
              row.inputs['Member ID'] ?? '',
              row.inputs['Drg No.'] ?? '',
              row.inputs['Steel Section & Size'] ?? '',
              row.inputs['Type of Surface Treatment'] ?? '',
              jsonEncode(row.inputs),
              jsonEncode(row.calculatedSnapshot),
              row.updatedAt.toIso8601String(),
            ]);
          }
          hasMoreSteel = steelPage.hasMore && steelPage.nextCursor != null;
          cursor = steelPage.nextCursor;
        }
        final purlins = await purlinRepository.watchProjectRows(key).first;
        for (final row in purlins) {
          allPurlins.add([
            project.id,
            project.name,
            row.buildingLabel ?? '',
            row.entryId,
            row.inputs['drg'] ?? '',
            row.inputs['section'] ?? '',
            row.inputs['qtyManual'] ?? '',
            jsonEncode(row.inputs),
            jsonEncode(row.calculatedSnapshot),
            row.updatedAt.toIso8601String(),
          ]);
        }
        final additional = await additionalRepository.watchRows(key).first;
        for (final row in additional) {
          allAdditional.add([
            project.id,
            project.name,
            row.buildingLabel ?? '',
            row.entryId,
            jsonEncode(row.inputs),
            row.updatedAt.toIso8601String(),
          ]);
        }
        final extras = await extraRepository.getRows(projectKey: key);
        for (final row in extras) {
          allExtras.add([
            project.id,
            project.name,
            row.buildingLabel ?? '',
            row.entryId,
            jsonEncode(row.inputs),
            row.updatedAt.toIso8601String(),
          ]);
        }

        final comments = await ref
            .read(commentRepositoryProvider)
            .watchComments(key)
            .first;
        for (final comment in comments) {
          allComments.add([
            project.id,
            project.name,
            comment.createdAt,
            comment.userName,
            comment.text,
            comment.userUid,
            comment.id,
          ]);
        }

        final revisions = await ref
            .read(revisionRepositoryProvider)
            .listRevisions(key);
        for (final revision in revisions) {
          allRevisions.add([
            project.id,
            project.name,
            revision.revision,
            revision.displayId,
            revision.isCurrent,
            revision.savedAt,
            revision.editorName,
            revision.editedBy,
            revision.localPrice,
            revision.osPrice,
            revision.hrs,
            revision.crs,
            revision.ratePerTon,
            revision.zp,
            revision.hdg,
            jsonEncode(_jsonSafe(revision.changes)),
          ]);
          allRevisionSnapshots.add([
            project.id,
            project.name,
            revision.revision,
            revision.displayId,
            jsonEncode(_jsonSafe(revision.snapshot)),
          ]);
        }
      }

      final matrix = await ref.read(costMatrixProvider.future);
      final users = await ref.read(userRepositoryProvider).listUsers();
      final activityLogs = await ref.read(allActivityLogsProvider.future);
      final steelSections = await ref.read(steelSectionsProvider.future);
      final purlinSections = await ref.read(
        purlin_section_admin.purlinSectionsProvider.future,
      );
      final currentAdmin = ref.read(currentUserProvider).valueOrNull;
      final adminKey = currentAdmin?.id ?? 'admin';
      final isDarkMode = ref.read(themeModeProvider);
      final accentScheme = ref.read(appAccentColorProvider(adminKey));
      final appSettingDocs = await FirebaseFirestore.instance
          .collection('app_settings')
          .get();
      final localPreferences = await SharedPreferences.getInstance();
      final tendererLabels = await ref
          .read(tendererLabelRepositoryProvider)
          .listLabels();
      final projectByKey = {
        for (final project in projects)
          if (project.projectKey != null) project.projectKey!: project,
      };
      final rawProjectFiles = localPreferences.getString('project_files');
      if (rawProjectFiles != null) {
        final decodedFiles = jsonDecode(rawProjectFiles);
        if (decodedFiles is Map) {
          for (final projectEntry in decodedFiles.entries) {
            final projectKey = projectEntry.key.toString();
            final project = projectByKey[projectKey];
            final files = projectEntry.value;
            if (files is! List) continue;
            for (final item in files) {
              if (item is! Map) continue;
              allProjectFiles.add([
                project?.id ?? '',
                project?.name ?? '',
                item['fileName'] ?? '',
                item['sizeBytes'] ?? 0,
                item['uploaderName'] ?? '',
                item['uploadedAt'] ?? '',
                item['id'] ?? '',
              ]);
            }
          }
        }
      }
      final excel = Excel.createExcel();
      final sheets = <_WorkbookSheetData>[
        _WorkbookSheetData(
          name: 'Project Cost Summary',
          description:
              'Tender overview and calculated section details for each project.',
          headers: ProjectCostSummaryExport.exportHeaders,
          rows: allCostSummaries,
        ),
        _WorkbookSheetData(
          name: 'Project Details',
          description:
              'All saved project fields. Full record JSON preserves nested fields such as milestones and contacts.',
          headers: const [
            'Project ID',
            'Project Name',
            'Status',
            'Revision',
            'Accepted Revision',
            'Category',
            'Department',
            'Estimator',
            'Assigned On',
            'Due On',
            'Submitted On',
            'Completed On',
            'Award Date',
            'State',
            'Address',
            'Distance km',
            'Size',
            'Local Price AUD',
            'Offshore Price AUD',
            'HRS',
            'CRS',
            'Rate per Ton',
            'ZP',
            'HDG',
            'Updated At',
            'Full Record JSON',
          ],
          rows: [
            for (final project in projects)
              [
                project.id,
                project.name,
                project.status.displayName,
                project.revision ?? project.revisionLetter,
                project.acceptedRevision ?? '',
                project.category,
                project.department,
                project.estimator,
                project.assignedOn,
                project.dueOn,
                project.submittedOn,
                project.completedOn,
                project.awardDate,
                project.state,
                project.address,
                project.distanceKm,
                project.size?.displayName ?? '',
                project.localPrice,
                project.osPrice,
                project.hrs,
                project.crs,
                project.ratePerTon,
                project.zp,
                project.hdg,
                project.updatedAt,
                jsonEncode(_jsonSafe(project.toJson())),
              ],
          ],
        ),
        _WorkbookSheetData(
          name: 'Steel Rows',
          description:
              'Saved steel calculator inputs and calculated snapshots by project and building.',
          headers: const [
            'Project ID',
            'Project Name',
            'Building',
            'Entry ID',
            'Member ID',
            'Drawing',
            'Section',
            'Treatment',
            'Inputs JSON',
            'Calculated Snapshot JSON',
            'Updated',
          ],
          rows: allSteel,
        ),
        _WorkbookSheetData(
          name: 'Purlin Rows',
          description:
              'Saved purlin calculator inputs and calculated snapshots.',
          headers: const [
            'Project ID',
            'Project Name',
            'Building',
            'Entry ID',
            'Drawing',
            'Section',
            'Quantity',
            'Inputs JSON',
            'Calculated Snapshot JSON',
            'Updated',
          ],
          rows: allPurlins,
        ),
        _WorkbookSheetData(
          name: 'Additional Items',
          description: 'Saved additional item calculator rows.',
          headers: const [
            'Project ID',
            'Project Name',
            'Building',
            'Entry ID',
            'Inputs JSON',
            'Updated',
          ],
          rows: allAdditional,
        ),
        _WorkbookSheetData(
          name: 'Extra Costs',
          description: 'Saved extra cost rows.',
          headers: const [
            'Project ID',
            'Project Name',
            'Building',
            'Entry ID',
            'Inputs JSON',
            'Updated',
          ],
          rows: allExtras,
        ),
        _WorkbookSheetData(
          name: 'Project Rates',
          description: 'Calculator rate overrides saved for each project.',
          headers: ['Project ID', 'Project Name', ..._steelRatesHeaderNames],
          rows: allProjectRates,
        ),
        _WorkbookSheetData(
          name: 'Steel Sections',
          description: 'Steel section catalogue used by the calculator.',
          headers: const [
            'Designation',
            'Material Type',
            'kg per m',
            'Area per m',
            'Rate per Tonne AUD',
          ],
          rows: [
            for (final section in steelSections)
              [
                section.designation,
                section.matType,
                section.kgPerM,
                section.areaPerM,
                section.ratePerTonne,
              ],
          ],
        ),
        _WorkbookSheetData(
          name: 'Purlin Sections',
          description: 'Purlin section catalogue and pricing data.',
          headers: const [
            'ID',
            'Section',
            'Description',
            'kg/m',
            'm²/m',
            'LM Rate',
            'Base',
            'Sort Base',
            'LM per Tonne',
            'Metroll Rate per Tonne',
            'Cost per LM',
            'Created',
            'Updated',
          ],
          rows: [
            for (final section in purlinSections)
              [
                section.id,
                section.section,
                section.descript,
                section.kgm,
                section.m2m,
                section.lmRate,
                section.base,
                section.sortBase,
                section.lmPerT,
                section.metrollRatePerT,
                section.costPerLm,
                section.createdAt,
                section.updatedAt,
              ],
          ],
        ),
        _WorkbookSheetData(
          name: 'Tenderer Labels',
          description:
              'Locally configured tenderer labels available in project forms.',
          headers: const ['Tenderer Label'],
          rows: [
            for (final label in tendererLabels) [label],
          ],
        ),
        _WorkbookSheetData(
          name: 'Project Files',
          description:
              'Attachment metadata stored on this device. File contents and machine-specific paths are not embedded in the workbook.',
          headers: const [
            'Project ID',
            'Project Name',
            'File Name',
            'Size (bytes)',
            'Uploaded By',
            'Uploaded At',
            'File ID',
          ],
          rows: allProjectFiles,
        ),
        _WorkbookSheetData(
          name: 'Cost Matrix',
          description:
              'Local/offshore price matrix and calculated net rates by cost type and tonnage band.',
          headers: const [
            'Serial',
            'Legend',
            'Tonnage Bands',
            'Tonnage From',
            'Tonnage To',
            'Cost Type',
            'Local Price',
            'Matrix',
            'Net Rate',
            'Off Shore Price',
            'Ref Values',
          ],
          rows: [
            for (
              var rateIndex = 0;
              rateIndex < CostMatrix.rateKeys.length;
              rateIndex++
            )
              for (
                var bandIndex = 0;
                bandIndex < matrix.bands.length;
                bandIndex++
              )
                [
                  bandIndex == 0 ? '${rateIndex + 1}' : '',
                  bandIndex == 0 ||
                          matrix.bands[bandIndex - 1].category !=
                              matrix.bands[bandIndex].category
                      ? matrix.bands[bandIndex].category
                      : '',
                  '${matrix.bands[bandIndex].tonnageBand}',
                  matrix.bands[bandIndex].fromTons,
                  matrix.bands[bandIndex].toTons,
                  CostMatrix.rateLabels[CostMatrix.rateKeys[rateIndex]]!,
                  _matrixLocalPrice(
                    matrix.bands[bandIndex],
                    CostMatrix.rateKeys[rateIndex],
                  ),
                  matrix.bands[bandIndex].matrixFactor,
                  _matrixNetRate(
                    matrix.bands[bandIndex],
                    CostMatrix.rateKeys[rateIndex],
                  ),
                  matrix.bands[bandIndex].offshorePrice(
                    CostMatrix.rateKeys[rateIndex],
                  ),
                  matrix.bands[bandIndex].matrixFactor,
                ],
          ],
        ),
        _WorkbookSheetData(
          name: 'Users',
          description:
              'Public account metadata only. Passwords and password hashes are never included.',
          headers: const [
            'User ID',
            'Username',
            'Full Name',
            'Role',
            'Active',
            'Created',
            'Last Login',
          ],
          rows: [
            for (final user in users)
              [
                user.id,
                user.username,
                user.fullName ?? '',
                user.role,
                user.isActive ? 'Yes' : 'No',
                user.createdAt,
                user.lastLogin,
              ],
          ],
        ),
        _WorkbookSheetData(
          name: 'Project Comments',
          description: 'Project discussion and update messages.',
          headers: const [
            'Project ID',
            'Project Name',
            'Created At',
            'Author',
            'Message',
            'Author ID',
            'Comment ID',
          ],
          rows: allComments,
        ),
        _WorkbookSheetData(
          name: 'Revision History',
          description:
              'Revision metadata, cost snapshots, and recorded changes.',
          headers: const [
            'Project ID',
            'Project Name',
            'Revision',
            'Display ID',
            'Accepted',
            'Saved At',
            'Editor',
            'Editor ID',
            'Local Price AUD',
            'Offshore Price AUD',
            'HRS',
            'CRS',
            'Rate per Ton',
            'ZP',
            'HDG',
            'Changes JSON',
          ],
          rows: allRevisions,
        ),
        _WorkbookSheetData(
          name: 'Revision Snapshots',
          description:
              'Complete project and calculator data snapshots saved with each revision.',
          headers: const [
            'Project ID',
            'Project Name',
            'Revision',
            'Display ID',
            'Snapshot JSON',
          ],
          rows: allRevisionSnapshots,
        ),
        _WorkbookSheetData(
          name: 'Activity Log',
          description:
              'Application actions, actors, timestamps, and change details.',
          headers: const [
            'Action',
            'User',
            'Description',
            'Project',
            'Target User',
            'Date and Time',
            'Status',
            'Changes (JSON)',
          ],
          rows: [
            for (final log in activityLogs)
              [
                log.action.displayName,
                log.userName,
                log.description,
                log.projectName ?? log.projectKey ?? '',
                log.targetUserName ?? log.targetUserId ?? '',
                log.timestamp,
                log.status ?? '',
                jsonEncode(_jsonSafe(log.changes ?? const {})),
              ],
          ],
        ),
        _WorkbookSheetData(
          name: 'App Settings',
          description:
              'Shared settings documents and the current administrator preferences on this device.',
          headers: const ['Setting', 'Value'],
          rows: [
            ['Admin Account', currentAdmin?.username ?? ''],
            ['Admin Dark Mode', isDarkMode],
            ['Admin Accent Scheme', accentScheme],
            for (final key in localPreferences.getKeys().where(
              (key) => key.startsWith('appAccentScheme_'),
            ))
              [key, localPreferences.getString(key) ?? ''],
            for (final doc in appSettingDocs.docs)
              ['${doc.id} JSON', jsonEncode(_jsonSafe(doc.data()))],
          ],
        ),
      ];
      _writeSheet(
        excel,
        'Read Me',
        'PW Tender Application — Data Export',
        'Generated ${DateTime.now().toLocal().toIso8601String()}. Workbook contains saved records and catalogue data from this application.',
        const ['Worksheet', 'Records', 'Contents'],
        [
          for (final sheet in sheets)
            [sheet.name, sheet.rows.length, sheet.description],
          ['Read Me', sheets.length, 'Workbook index and export information.'],
        ],
      );
      for (final sheet in sheets) {
        _writeSheet(
          excel,
          sheet.name,
          sheet.name,
          sheet.description,
          sheet.headers,
          sheet.rows,
        );
      }
      excel.delete('Sheet1');

      final bytes = excel.encode();
      if (bytes == null) throw Exception('Excel file could not be encoded');
      final filename =
          'PW_Tender_All_Data_${DateTime.now().toIso8601String().substring(0, 10)}.xlsx';
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Download application data',
        fileName: filename,
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (path == null) return;
      await File(path).writeAsBytes(bytes, flush: true);
      if (mounted) {
        _message(
          'Downloaded ${sheets.length} formatted data sheets.',
          success: true,
        );
      }
    } catch (error) {
      if (mounted) _message('Export failed: $error');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _writeSheet(
    Excel excel,
    String name,
    String title,
    String subtitle,
    List<String> headers,
    List<List<Object?>> rows,
  ) {
    final sheet = excel[name];
    final titleStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#173B63'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      bold: true,
      fontSize: 16,
      verticalAlign: VerticalAlign.Center,
    );
    final subtitleStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#EAF2F8'),
      fontColorHex: ExcelColor.fromHexString('#425466'),
      italic: true,
      fontSize: 10,
      textWrapping: TextWrapping.WrapText,
    );
    final headerStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#1C75BC'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
    );
    final evenRowStyle = CellStyle(
      fontSize: 10,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#F4F7FA'),
    );
    final oddRowStyle = CellStyle(
      fontSize: 10,
      verticalAlign: VerticalAlign.Center,
    );
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: headers.length - 1, rowIndex: 0),
    );
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
      ..value = TextCellValue(title)
      ..cellStyle = titleStyle;
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1),
      CellIndex.indexByColumnRow(columnIndex: headers.length - 1, rowIndex: 1),
    );
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1))
      ..value = TextCellValue(subtitle)
      ..cellStyle = subtitleStyle;
    for (var column = 0; column < headers.length; column++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 3),
      );
      cell.value = TextCellValue(headers[column]);
      cell.cellStyle = headerStyle;
      sheet.setColumnWidth(column, _columnWidth(headers[column]));
    }
    for (var row = 0; row < rows.length; row++) {
      for (var column = 0; column < headers.length; column++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row + 4),
        );
        final value = column < rows[row].length ? rows[row][column] : null;
        cell.value = _cellValue(value);
        final bodyStyle = row.isEven ? evenRowStyle : oddRowStyle;
        if (value is num) {
          cell.cellStyle = bodyStyle.copyWith(
            numberFormat: NumFormat.custom(
              formatCode: _isCurrencyHeader(headers[column])
                  ? (name == 'Project Cost Summary'
                        ? r'"AUD " #,##0.00'
                        : r'"AUD " #,##0')
                  : '#,##0.###',
            ),
          );
        } else if (headers[column].contains('JSON') ||
            headers[column] == 'Message' ||
            headers[column] == 'Contents') {
          cell.cellStyle = CellStyle(
            fontSize: 10,
            backgroundColorHex: row.isEven
                ? ExcelColor.fromHexString('#F4F7FA')
                : ExcelColor.fromHexString('#FFFFFF'),
            textWrapping: TextWrapping.WrapText,
            verticalAlign: VerticalAlign.Top,
          );
          sheet.setRowHeight(row + 4, 60);
        } else {
          cell.cellStyle = bodyStyle;
        }
      }
    }
    sheet.setRowHeight(0, 30);
    sheet.setRowHeight(1, 30);
    sheet.setRowHeight(3, 32);
  }

  CellValue _cellValue(Object? value) {
    if (value is int) return IntCellValue(value);
    if (value is num) return DoubleCellValue(value.toDouble());
    if (value is bool) return BoolCellValue(value);
    if (value is DateTime) return TextCellValue(value.toIso8601String());
    return TextCellValue(value?.toString() ?? '');
  }

  double _columnWidth(String header) {
    if (header.contains('JSON')) return 54;
    if (header.contains('Description') || header == 'Message') return 40;
    if (header.contains('Project Name') || header == 'Address') return 28;
    if (header.length > 20) return 24;
    if (header.length > 12) return 18;
    return 14;
  }

  bool _isCurrencyHeader(String header) =>
      header.toLowerCase().contains('price') ||
      header.toLowerCase().contains('cost') ||
      header.toLowerCase().contains('rate') ||
      header.toLowerCase().contains('aud');

  Object? _jsonSafe(Object? value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is DateTime) return value.toIso8601String();
    if (value is GeoPoint) {
      return {'latitude': value.latitude, 'longitude': value.longitude};
    }
    if (value is Blob) return base64Encode(value.bytes);
    if (value is Map) {
      return value.map(
        (key, nestedValue) => MapEntry('$key', _jsonSafe(nestedValue)),
      );
    }
    if (value is Iterable) return value.map(_jsonSafe).toList();
    return value;
  }

  Object _matrixLocalPrice(CostMatrixBand band, String key) =>
      CostMatrix.percentageKeys.contains(key)
      ? '${_numberForMatrix(band.localPrice(key))}%'
      : band.localPrice(key);

  Object _matrixNetRate(CostMatrixBand band, String key) =>
      CostMatrix.percentageKeys.contains(key) ? 0 : band.netRate(key);

  String _numberForMatrix(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(currentUserProvider).valueOrNull;
    final userKey = admin?.id ?? 'admin';
    final isDarkMode = ref.watch(themeModeProvider);
    final accentScheme = ref.watch(appAccentColorProvider(userKey));
    return AppShell(
      sidebarItems: const [
        SidebarItem(label: 'Users', icon: Icons.people, route: '/admin'),
        SidebarItem(
          label: 'Steel Rate Card',
          icon: Icons.table_chart,
          route: '/admin/steel-rate-card',
        ),
        SidebarItem(
          label: 'Purlins Section Management',
          icon: Icons.view_column,
          route: '/admin/purlin-sections',
        ),
        SidebarItem(
          label: 'Cost Matrix',
          icon: Icons.price_change_outlined,
          route: '/admin/cost-matrix',
        ),
        SidebarItem(
          label: 'Settings',
          icon: Icons.settings,
          route: '/admin/settings',
        ),
      ],
      currentRoute: '/admin/settings',
      disableScroll: true,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const PageHeading(
            eyebrow: 'ADMIN PORTAL',
            title: 'Settings',
            subtitle:
                'Administrator security and complete application data export',
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.palette_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Administrator preferences',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose the appearance used by the application on this device.',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Dark mode'),
                    subtitle: Text(
                      isDarkMode
                          ? 'Dark appearance is enabled'
                          : 'Light appearance is enabled',
                    ),
                    value: isDarkMode,
                    onChanged: (value) =>
                        ref.read(themeModeProvider.notifier).setDarkMode(value),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Accent colour',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: AppAccentColorNotifier.schemes.entries.map((
                      entry,
                    ) {
                      return ChoiceChip(
                        label: Text(AppAccentColorNotifier.labels[entry.key]!),
                        avatar: CircleAvatar(
                          radius: 8,
                          backgroundColor: entry.value,
                        ),
                        selected: accentScheme == entry.key,
                        onSelected: (_) => ref
                            .read(appAccentColorProvider(userKey).notifier)
                            .setScheme(entry.key),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Change administrator password',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Use at least 8 characters, including a letter and a number.',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _passwordField('Current password', _currentPassword),
                  _passwordField('New password', _newPassword),
                  _passwordField('Confirm new password', _confirmPassword),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _isChangingPassword ? null : _changePassword,
                      icon: _isChangingPassword
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_reset_outlined),
                      label: const Text('Update Password'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Download all application data',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Creates one formatted Excel workbook with project cost summaries, project details, steel and purlin rows, additional items, extra costs, the cost matrix, user account metadata, and activity history.',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _isExporting ? null : _exportAllData,
                      icon: _isExporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_outlined),
                      label: Text(
                        _isExporting
                            ? 'Preparing workbook...'
                            : 'Download Excel Workbook',
                      ),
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

  Widget _passwordField(String label, TextEditingController controller) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SizedBox(
          width: 440,
          child: TextField(
            controller: controller,
            obscureText: true,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
      );
}
