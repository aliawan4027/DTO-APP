import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

const checkValue = 'CHECK';

class CalculatedCell extends StatelessWidget {
  final String label;
  final dynamic value;
  final String? hint;

  const CalculatedCell({
    super.key,
    required this.label,
    required this.value,
    this.hint,
  });

  String _formatValue(dynamic val) {
    if (val == checkValue || val == null || val == '-') {
      return '-';
    }

    if (val is String) return val;

    final num_ = val is double
        ? val
        : (val is int ? val.toDouble() : double.tryParse(val.toString()));
    if (num_ == null) return '-';

    // Format based on label
    if (label.contains('COST') ||
        label.contains('Cost') ||
        label == r'Cost $' ||
        label == 'Delivery') {
      return '\$${num_.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
    }

    if (label.contains('Mass') ||
        label.contains('Area') ||
        label.contains('Load')) {
      return num_.toStringAsFixed(3);
    }

    if (label == 'Total hrs' || label == 'Delivery Load') {
      return num_.toStringAsFixed(3);
    }

    return num_.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final isCheck = value == checkValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 11),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: AppTheme.spacing8 / 2),
        Container(
          padding: EdgeInsets.all(AppTheme.spacing12),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F5F8),
            borderRadius: BorderRadius.circular(AppTheme.radiusInput),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          child: Row(
            children: [
              Icon(
                Icons.lock_outline,
                size: 16,
                color: AppColors.textSecondary,
              ),
              SizedBox(width: AppTheme.spacing8),
              Expanded(
                child: Text(
                  _formatValue(value),
                  textAlign: TextAlign.right,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isCheck)
                Padding(
                  padding: EdgeInsets.only(left: AppTheme.spacing8),
                  child: SafeTooltip(
                    message: 'Needs: ${hint ?? 'inputs'}',
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7C600),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (isCheck)
          Padding(
            padding: EdgeInsets.only(top: AppTheme.spacing8 / 2),
            child: Text(
              'Needs: ${hint ?? 'inputs'}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 9,
                color: const Color(0xFFF7C600),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}
