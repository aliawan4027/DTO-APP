import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../data/models/activity_log.dart';
import '../../../core/utils/responsive.dart';
import '../../admin/presentation/widgets/history_log_table.dart';
import '../widgets/user_activity_log_table.dart';

/// Dedicated history log screen
/// Shows user activity logs for regular users
/// Shows system activity logs for admins
class HistoryLogScreen extends ConsumerWidget {
  const HistoryLogScreen({super.key});

  Future<void> _exportToExcel(
    BuildContext context,
    WidgetRef ref,
    bool isAdmin,
  ) async {
    try {
      // Get logs based on user type
      final currentUser = ref.read(currentUserProvider).value;
      if (currentUser == null) return;

      final logsAsync = isAdmin
          ? await ref.read(allActivityLogsProvider.future)
          : await ref.read(userActivityLogsProvider(currentUser.id).future);

      final logs = isAdmin
          ? logsAsync
          : logsAsync.where((log) => log.action.isUserAction).toList();

      if (logs.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No activity logs to export'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
        return;
      }

      // Create Excel file
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Activity Log'];

      // Set column widths
      sheetObject.setColumnWidth(0, 20); // Action
      sheetObject.setColumnWidth(1, 25); // User
      sheetObject.setColumnWidth(2, 30); // Description
      sheetObject.setColumnWidth(3, 25); // Project
      sheetObject.setColumnWidth(4, 15); // Date
      sheetObject.setColumnWidth(5, 12); // Time
      sheetObject.setColumnWidth(6, 12); // Status

      // Header row with styling
      final headerStyle = CellStyle(
        backgroundColorHex: ExcelColor.fromHexString('#1e3a8a'),
        fontColorHex: ExcelColor.fromHexString('#ffffff'),
        bold: true,
        fontSize: 12,
      );

      final headers = [
        'ACTION',
        'USER',
        'DESCRIPTION',
        'PROJECT',
        'DATE',
        'TIME',
        'STATUS',
      ];
      for (var i = 0; i < headers.length; i++) {
        var cell = sheetObject.cell(
          CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        );
        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      // Data rows
      for (var i = 0; i < logs.length; i++) {
        final log = logs[i];
        final rowIndex = i + 1;

        // Action
        sheetObject
            .cell(
              CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex),
            )
            .value = TextCellValue(
          '${log.action.icon} ${log.action.displayName}',
        );

        // User
        sheetObject
            .cell(
              CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIndex),
            )
            .value = TextCellValue(
          log.userName,
        );

        // Description
        sheetObject
            .cell(
              CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: rowIndex),
            )
            .value = TextCellValue(
          log.description,
        );

        // Project
        sheetObject
            .cell(
              CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: rowIndex),
            )
            .value = TextCellValue(
          log.projectName ?? log.projectKey ?? '',
        );

        // Date
        sheetObject
            .cell(
              CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: rowIndex),
            )
            .value = TextCellValue(
          log.formattedDate,
        );

        // Time
        sheetObject
            .cell(
              CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: rowIndex),
            )
            .value = TextCellValue(
          log.formattedTime,
        );

        // Status with color
        final statusCell = sheetObject.cell(
          CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: rowIndex),
        );
        statusCell.value = TextCellValue(log.status ?? 'Unknown');

        // Color code status
        if (log.status?.toLowerCase() == 'success') {
          statusCell.cellStyle = CellStyle(
            backgroundColorHex: ExcelColor.fromHexString('#dcfce7'),
            fontColorHex: ExcelColor.fromHexString('#166534'),
          );
        } else if (log.status?.toLowerCase() == 'failed' ||
            log.status?.toLowerCase() == 'error') {
          statusCell.cellStyle = CellStyle(
            backgroundColorHex: ExcelColor.fromHexString('#fee2e2'),
            fontColorHex: ExcelColor.fromHexString('#991b1b'),
          );
        }
      }

      // Get Desktop path
      final desktopPath = '${Platform.environment['USERPROFILE']}\\Desktop';
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'Activity_Log_$timestamp.xlsx';
      final filePath = '$desktopPath\\$fileName';

      // Save file
      final fileBytes = excel.save();
      if (fileBytes != null) {
        File(filePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(fileBytes);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Exported ${logs.length} logs to Desktop\\$fileName',
              ),
              backgroundColor: AppColors.success,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Open Folder',
                textColor: Colors.white,
                onPressed: () {
                  Process.run('explorer.exe', [desktopPath]);
                },
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting logs: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).value;
    final isAdmin = currentUser?.isAdmin ?? false;

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/history-log',
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(
            Responsive.padding(MediaQuery.of(context).size.width),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PRECISE WAY ENGINEERING',
                          style: AppTheme.eyebrow,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAdmin ? 'System Activity Log' : 'Your Activity Log',
                          style: AppTheme.heading2,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAdmin
                              ? 'Track all system and user management activities'
                              : 'Track all your project activities',
                          style: AppTheme.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  OutlinedButton.icon(
                    onPressed: () => _exportToExcel(context, ref, isAdmin),
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Export'),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // ── Activity Log Table ────────────────────────────
              if (isAdmin)
                HistoryLogTable(maxRows: 100)
              else
                UserActivityLogTable(maxRows: 100),
            ],
          ),
        ),
      ),
    );
  }
}
