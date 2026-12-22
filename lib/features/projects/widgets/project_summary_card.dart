import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/create_project_provider.dart';

/// Static project summary card with live field preview and "Sure to Proceed" button.
class ProjectSummaryCard extends StatelessWidget {
  final CreateProjectFormState formState;
  final VoidCallback onProceed; // triggers confirmation dialog in parent

  const ProjectSummaryCard({
    super.key,
    required this.formState,
    required this.onProceed,
  });

  String get _projId {
    if (formState.assignedOn == null) return '-';
    final yy = formState.assignedOn!.year.toString().substring(2);
    return 'PW${yy}001-A'; // preview; exact number assigned on save
  }

  String _date(DateTime? d) =>
      d == null ? '-' : DateFormat('dd/MM/yyyy').format(d);

  String get _address {
    if (formState.address.isEmpty || formState.latitude == null) return '-';
    return formState.address;
  }

  int get _pct => formState.totalCount > 0
      ? (formState.completedCount / formState.totalCount * 100).round()
      : 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── blue header ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Project Summary',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                Text(
                  '$_pct%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // ── progress bar ─────────────────────────────────────
          Stack(
            children: [
              Container(height: 4, color: AppColors.border),
              FractionallySizedBox(
                widthFactor: _pct / 100,
                child: Container(height: 4, color: AppColors.success),
              ),
            ],
          ),

          // ── completion counter ───────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Text(
              'Completed ${formState.completedCount}/${formState.totalCount}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // ── field rows ───────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Column(
              children: [
                _row('Proj ID', _projId),
                _row(
                  'Proj Name',
                  formState.projectName.isEmpty ? '-' : formState.projectName,
                ),
                _row('Proj Status', formState.status?.displayName ?? '-'),
                _row(
                  'Tenderers',
                  formState.tenderers.isEmpty
                      ? '-'
                      : formState.tenderers.join(', '),
                ),
                _row('Cat', formState.category ?? '-'),
                _row('Estimator', formState.estimator ?? '-'),
                _row('Due On', _date(formState.dueOn)),
                _row('Assigned On', _date(formState.assignedOn)),
                _row(
                  'SOW',
                  formState.buildingLabels.isEmpty
                      ? '-'
                      : formState.buildingLabels.join(', '),
                ),
                _row('State', formState.state ?? '-'),
                _row('Address', _address),
                _row(
                  'Distance',
                  formState.distance.isEmpty ? '-' : '${formState.distance} km',
                ),
              ],
            ),
          ),

          // ── Sure to Proceed button ───────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: ElevatedButton(
              onPressed: formState.isValid ? onProceed : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: formState.isValid
                    ? AppColors.primaryBlue
                    : AppColors.inputBorder,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.inputBorder,
                disabledForegroundColor: AppColors.textMuted,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: Text(
                formState.isValid
                    ? 'Sure to Proceed'
                    : '${formState.completedCount}/${formState.totalCount} fields done',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}
