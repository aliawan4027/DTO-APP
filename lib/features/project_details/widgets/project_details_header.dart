import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';

/// Header for Project Details screen
class ProjectDetailsHeader extends StatelessWidget {
  final int projectCount;

  const ProjectDetailsHeader({super.key, required this.projectCount});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final padding = Responsive.padding(screenWidth);
    final headingScale = Responsive.headingScale(screenWidth);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: const BoxDecoration(color: Colors.transparent),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PRECISE WAY ENGINEERING',
                  style: TextStyle(
                    fontSize: 11 * headingScale,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 4 * headingScale),
                Text(
                  'Project Details',
                  style: TextStyle(
                    fontSize: 28 * headingScale,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4 * headingScale),
                Text(
                  _getSubtitle(projectCount),
                  style: TextStyle(
                    fontSize: 14 * headingScale,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getSubtitle(int count) {
    if (count == 0) return 'No projects';
    if (count == 1) return '1 project';
    return '$count projects';
  }
}
