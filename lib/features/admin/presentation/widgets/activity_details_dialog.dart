import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/activity_log.dart';

/// Dialog showing full details of an activity log entry
class ActivityDetailsDialog extends StatelessWidget {
  final ActivityLog log;

  const ActivityDetailsDialog({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Text(log.action.icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(log.action.displayName, style: AppTheme.heading3),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User info
            _DetailRow(label: 'User', value: log.userName, icon: Icons.person),
            const Divider(height: 24),

            // Timestamp
            Row(
              children: [
                Expanded(
                  child: _DetailRow(
                    label: 'Date',
                    value: log.formattedDate,
                    icon: Icons.calendar_today,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _DetailRow(
                    label: 'Time',
                    value: log.formattedTime,
                    icon: Icons.access_time,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // Status
            _DetailRow(
              label: 'Status',
              value: log.status ?? 'Unknown',
              icon: Icons.check_circle,
            ),
            const Divider(height: 24),

            // Description
            _DetailRow(
              label: 'Description',
              value: log.description,
              icon: Icons.description,
            ),

            // Project info (if applicable)
            if (log.projectKey != null) ...[
              const Divider(height: 24),
              _DetailRow(
                label: 'Project',
                value: log.projectName ?? log.projectKey ?? 'Unknown',
                icon: Icons.folder,
              ),
            ],

            // Device info (if available)
            if (log.deviceInfo != null) ...[
              const Divider(height: 24),
              _DetailRow(
                label: 'Device',
                value: log.deviceInfo!,
                icon: Icons.devices,
              ),
            ],

            // IP Address (if available)
            if (log.ipAddress != null) ...[
              const Divider(height: 24),
              _DetailRow(
                label: 'IP Address',
                value: log.ipAddress!,
                icon: Icons.cloud,
              ),
            ],

            // Changes details (for edits)
            if (log.changes != null && log.changes!.isNotEmpty) ...[
              const Divider(height: 24),
              _ChangesSummary(changes: log.changes!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
      insetPadding: const EdgeInsets.all(24),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;

  const _DetailRow({required this.label, required this.value, this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: AppColors.primaryBlue),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppTheme.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              value,
              style: AppTheme.bodySmall.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangesSummary extends StatelessWidget {
  final Map<String, dynamic> changes;

  const _ChangesSummary({required this.changes});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.history, size: 16, color: AppColors.primaryBlue),
            const SizedBox(width: 8),
            Text(
              'Changes Made',
              style: AppTheme.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.pageBackground,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: changes.entries.map((entry) {
              final key = entry.key;
              final value = entry.value;

              if (value is Map && value.containsKey('before')) {
                // Before/after change
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        key,
                        style: AppTheme.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.danger.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${value['before']}',
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppColors.danger,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${value['after']}',
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppColors.success,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              } else {
                // Simple value change
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        key,
                        style: AppTheme.bodySmall.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '$value',
                        style: AppTheme.bodySmall.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }
            }).toList(),
          ),
        ),
      ],
    );
  }
}
