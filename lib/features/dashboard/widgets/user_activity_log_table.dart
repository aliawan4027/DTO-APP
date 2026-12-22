import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../data/models/activity_log.dart';
import '../../admin/presentation/widgets/activity_details_dialog.dart';

/// User's personal activity log table for user dashboard
/// Shows only project-related activities (project created, edited, commented, etc.)
class UserActivityLogTable extends ConsumerWidget {
  final int maxRows;

  const UserActivityLogTable({super.key, this.maxRows = 10});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).value;
    final sw = MediaQuery.of(context).size.width;

    if (currentUser == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final logsAsync = ref.watch(userActivityLogsProvider(currentUser.id));

    return logsAsync.when(
      data: (allLogs) {
        // Filter to only user-side actions (projects, comments, files)
        final userLogs = allLogs
            .where((log) => log.action.isUserAction)
            .toList();
        final displayLogs = userLogs.take(maxRows).toList();

        if (displayLogs.isEmpty) {
          return _EmptyActivityState();
        }

        return _UserActivityTable(logs: displayLogs, screenWidth: sw);
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) =>
          Center(child: Text('Error loading activity: $error')),
    );
  }
}

class _UserActivityTable extends ConsumerWidget {
  final List<ActivityLog> logs;
  final double screenWidth;

  const _UserActivityTable({required this.logs, required this.screenWidth});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Responsive column widths
    final actionWidth = screenWidth < 1200 ? 120.0 : 150.0;
    final dateWidth = 100.0;
    final timeWidth = 80.0;
    final statusWidth = 90.0;
    final actionButtonWidth = 100.0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: DataTable(
          horizontalMargin: 16,
          columnSpacing: 12,
          columns: [
            DataColumn(
              label: SizedBox(
                width: actionWidth,
                child: Text(
                  'ACTION',
                  style: AppTheme.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: dateWidth,
                child: Text(
                  'DATE',
                  style: AppTheme.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: timeWidth,
                child: Text(
                  'TIME',
                  style: AppTheme.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: statusWidth,
                child: Text(
                  'STATUS',
                  style: AppTheme.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            DataColumn(
              label: SizedBox(
                width: actionButtonWidth,
                child: Text(
                  'DETAILS',
                  style: AppTheme.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
          rows: logs
              .map(
                (log) => DataRow(
                  cells: [
                    DataCell(
                      SizedBox(
                        width: actionWidth,
                        child: Tooltip(
                          message: log.action.displayName,
                          child: Row(
                            children: [
                              Text(
                                log.action.icon,
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  log.action.displayName,
                                  style: AppTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: dateWidth,
                        child: Text(
                          log.formattedDate,
                          style: AppTheme.bodySmall,
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: timeWidth,
                        child: Text(
                          log.formattedTime,
                          style: AppTheme.bodySmall,
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: statusWidth,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(
                              log.status,
                            ).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: _statusColor(
                                log.status,
                              ).withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            log.status ?? 'Unknown',
                            style: AppTheme.bodySmall.copyWith(
                              color: _statusColor(log.status),
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: actionButtonWidth,
                        child: Align(
                          alignment: Alignment.center,
                          child: OutlinedButton.icon(
                            onPressed: () => _showDetailsDialog(context, log),
                            icon: const Icon(Icons.visibility, size: 14),
                            label: const Text('View'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Color _statusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
        return AppColors.success;
      case 'failed':
      case 'error':
        return AppColors.danger;
      case 'pending':
        return AppColors.statusLive;
      default:
        return AppColors.textSecondary;
    }
  }

  void _showDetailsDialog(BuildContext context, ActivityLog log) {
    showDialog(
      context: context,
      builder: (context) => ActivityDetailsDialog(log: log),
    );
  }
}

class _EmptyActivityState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_outlined, size: 48, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              'No activity yet',
              style: AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Your activity will appear here',
              style: AppTheme.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
