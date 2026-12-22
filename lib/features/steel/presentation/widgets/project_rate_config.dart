import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../core/providers/repositories_provider.dart';
import '../../../../data/models/project.dart';

/// Widget to configure project-specific steel calculation rates
class ProjectRateConfig extends ConsumerStatefulWidget {
  final String projectKey;

  const ProjectRateConfig({super.key, required this.projectKey});

  @override
  ConsumerState<ProjectRateConfig> createState() => _ProjectRateConfigState();
}

class _ProjectRateConfigState extends ConsumerState<ProjectRateConfig> {
  late Map<String, TextEditingController> _controllers;
  bool _isEditing = false;
  bool _isSaving = false;
  String _processingComplexity = 'Simple'; // Default complexity
  String _fabricationComplexity = 'Simple'; // Default: Simple (100)
  String _installationCategory = 'CC2'; // Default: CC2 (no margin)

  // Processing complexity mapping
  static const Map<String, double> _processingRates = {
    'Simple': 350.0,
    'Moderate': 400.0,
    'Intense': 450.0,
    'Complex': 500.0,
  };

  // Fabrication complexity mapping
  static const Map<String, double> _fabricationMultipliers = {
    'Simple': 100.0,
    'Moderate': 125.0,
    'Intense': 150.0,
    'Complex': 200.0,
  };

  // Installation category mapping
  static const Map<String, double> _installationMargins = {
    'CC2': 0.0, // No margin
    'CC3': 0.15, // 15% margin
  };

  @override
  void initState() {
    super.initState();
    _controllers = {
      'weldAllowance': TextEditingController(),
      'massIncludingW': TextEditingController(),
      'processing': TextEditingController(),
      'totalHrs': TextEditingController(),
      'indirect': TextEditingController(),
      'installationCost': TextEditingController(),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _loadCurrentValues(Project project) {
    _controllers['weldAllowance']!.text =
        (project.weldAllowanceMultiplier ?? 1.15).toString();
    _controllers['massIncludingW']!.text =
        (project.massIncludingWMultiplier ?? 1.15).toString();
    _controllers['totalHrs']!.text = (project.totalHrsMultiplier ?? 20.0)
        .toString();
    _controllers['indirect']!.text = (project.indirectCostRate ?? 450.0)
        .toString();
    _controllers['installationCost']!.text =
        (project.installationCostRate ?? 0.0).toString();

    // Find the complexity level from processing rate
    final currentRate = project.processingRate ?? 350.0;
    _processingComplexity = _processingRates.entries
        .firstWhere(
          (entry) => entry.value == currentRate,
          orElse: () => MapEntry('Simple', 350.0),
        )
        .key;

    // Find the fabrication complexity level
    final currentFabMultiplier = project.fabricationComplexity ?? 100.0;
    _fabricationComplexity = _fabricationMultipliers.entries
        .firstWhere(
          (entry) => entry.value == currentFabMultiplier,
          orElse: () => MapEntry('Simple', 100.0),
        )
        .key;

    // Load installation category
    _installationCategory = project.installationCategory ?? 'CC2';
  }

  Future<void> _saveRates(Project project) async {
    setState(() => _isSaving = true);

    try {
      final weldAllowance =
          double.tryParse(_controllers['weldAllowance']!.text) ?? 1.15;
      final massIncludingW =
          double.tryParse(_controllers['massIncludingW']!.text) ?? 1.15;
      final processing =
          _processingRates[_processingComplexity] ??
          350.0; // Use dropdown value
      final fabrication =
          _fabricationMultipliers[_fabricationComplexity] ??
          100.0; // Use dropdown value
      final totalHrs = double.tryParse(_controllers['totalHrs']!.text) ?? 20.0;
      final indirect = double.tryParse(_controllers['indirect']!.text) ?? 450.0;
      final installationCost =
          double.tryParse(_controllers['installationCost']!.text) ?? 0.0;

      // Update project with new rates and installation category
      final updatedProject = project.copyWith(
        weldAllowanceMultiplier: weldAllowance,
        massIncludingWMultiplier: massIncludingW,
        processingRate: processing,
        fabricationComplexity: fabrication,
        totalHrsMultiplier: totalHrs,
        indirectCostRate: indirect,
        installationCostRate: installationCost,
        installationCategory: _installationCategory,
      );

      await ref.read(projectRepositoryProvider).updateProject(updatedProject);

      if (!mounted) return;

      setState(() {
        _isEditing = false;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Project rates updated successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating rates: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _resetToDefaults() {
    _controllers['weldAllowance']!.text = '1.15';
    _controllers['massIncludingW']!.text = '1.15';
    _processingComplexity = 'Simple'; // Reset to Simple
    _fabricationComplexity = 'Simple'; // Reset to Simple (100)
    _installationCategory = 'CC2'; // Reset to CC2
    _controllers['totalHrs']!.text = '20.0';
    _controllers['indirect']!.text = '450.0';
    _controllers['installationCost']!.text = '0.0';
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(watchProjectsProvider);

    return projectsAsync.when(
      data: (projects) {
        final project = projects.cast<Project?>().firstWhere(
          (p) => p?.projectKey == widget.projectKey,
          orElse: () => null,
        );

        if (project == null) {
          return const SizedBox.shrink();
        }

        // Load current values if not editing
        if (!_isEditing) {
          _loadCurrentValues(project);
        }

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppTheme.spacing12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
            borderRadius: BorderRadius.circular(6),
            color: AppColors.primaryBlue.withValues(alpha: 0.02),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.tune,
                          size: 14,
                          color: AppColors.primaryBlue,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Project Calculation Rates',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryBlue,
                                  fontSize: 12,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_isEditing)
                    TextButton.icon(
                      onPressed: () {
                        setState(() => _isEditing = true);
                        _loadCurrentValues(project);
                      },
                      icon: Icon(Icons.edit, size: 14),
                      label: Text('Edit', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryBlue,
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 8),
              // Keep the editable project variables compact in a narrow panel.
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  _buildRateField(
                    label: 'Weld Connection',
                    key: 'weldAllowance',
                    hint: 'Multiplier',
                    enabled: _isEditing,
                  ),
                  _buildRateField(
                    label: 'Mass (T) including W',
                    key: 'massIncludingW',
                    hint: 'Multiplier',
                    enabled: _isEditing,
                  ),
                  _buildProcessingDropdown(enabled: _isEditing),
                  _buildFabricationComplexityDropdown(enabled: _isEditing),
                  _buildRateField(
                    label: 'Total Hrs (per T)',
                    key: 'totalHrs',
                    hint: 'Multiplier',
                    enabled: _isEditing,
                  ),
                  _buildRateField(
                    label: 'Indirect Cost (per T)',
                    key: 'indirect',
                    hint: 'Rate',
                    enabled: _isEditing,
                  ),
                  _buildRateField(
                    label: 'Installation Cost (per T)',
                    key: 'installationCost',
                    hint: 'Rate',
                    enabled: _isEditing,
                  ),
                  _buildInstallationCategoryDropdown(enabled: _isEditing),
                ],
              ),
              // Action buttons when editing
              if (_isEditing) ...[
                SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        setState(() => _isEditing = false);
                        _loadCurrentValues(project);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        textStyle: TextStyle(fontSize: 11),
                      ),
                      child: Text('Cancel'),
                    ),
                    OutlinedButton(
                      onPressed: _resetToDefaults,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        textStyle: TextStyle(fontSize: 11),
                      ),
                      child: Text('Reset'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : () => _saveRates(project),
                      icon: _isSaving
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(Icons.save, size: 14),
                      label: Text(
                        _isSaving ? 'Saving...' : 'Save',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, st) => const SizedBox.shrink(),
    );
  }

  Widget _buildRateField({
    required String label,
    required String key,
    required String hint,
    required bool enabled,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: enabled ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: SizedBox(
            width: 92,
            height: 27,
            child: TextFormField(
              controller: _controllers[key],
              enabled: enabled,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(fontSize: 9),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                isDense: true,
                filled: !enabled,
                fillColor: enabled
                    ? null
                    : AppColors.textSecondary.withValues(alpha: 0.05),
              ),
              style: const TextStyle(fontSize: 10.5),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProcessingDropdown({required bool enabled}) {
    return Row(
      children: [
        Expanded(child: _compactLabel('Processing', enabled)),
        const SizedBox(width: 5),
        Flexible(
          child: SizedBox(
            width: 92,
            height: 27,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _processingComplexity,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                isDense: true,
                filled: !enabled,
                fillColor: enabled
                    ? null
                    : AppColors.textSecondary.withValues(alpha: 0.05),
              ),
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textPrimary,
              ),
              items: _processingRates.keys.map((complexity) {
                return DropdownMenuItem<String>(
                  value: complexity,
                  child: Text(
                    complexity,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5),
                  ),
                );
              }).toList(),
              onChanged: enabled
                  ? (value) {
                      if (value != null) {
                        setState(() => _processingComplexity = value);
                      }
                    }
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFabricationComplexityDropdown({required bool enabled}) {
    return Row(
      children: [
        Expanded(child: _compactLabel('Feb/Cost Complexity', enabled)),
        const SizedBox(width: 5),
        Flexible(
          child: SizedBox(
            width: 92,
            height: 27,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _fabricationComplexity,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                isDense: true,
                filled: !enabled,
                fillColor: enabled
                    ? null
                    : AppColors.textSecondary.withValues(alpha: 0.05),
              ),
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textPrimary,
              ),
              items: _fabricationMultipliers.keys.map((complexity) {
                final mult = _fabricationMultipliers[complexity]!.toInt();
                return DropdownMenuItem<String>(
                  value: complexity,
                  child: Text(
                    '$complexity (×$mult)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5),
                  ),
                );
              }).toList(),
              onChanged: enabled
                  ? (value) {
                      if (value != null) {
                        setState(() => _fabricationComplexity = value);
                      }
                    }
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInstallationCategoryDropdown({required bool enabled}) {
    return Row(
      children: [
        Expanded(child: _compactLabel('Category', enabled)),
        const SizedBox(width: 5),
        Flexible(
          child: SizedBox(
            width: 92,
            height: 27,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _installationCategory,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                isDense: true,
                filled: !enabled,
                fillColor: enabled
                    ? null
                    : AppColors.textSecondary.withValues(alpha: 0.05),
              ),
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textPrimary,
              ),
              items: _installationMargins.keys.map((category) {
                final margin = _installationMargins[category]!;
                final display = margin == 0
                    ? '$category (0%)'
                    : '$category (+${(margin * 100).toInt()}%)';
                return DropdownMenuItem<String>(
                  value: category,
                  child: Text(
                    display,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5),
                  ),
                );
              }).toList(),
              onChanged: enabled
                  ? (value) {
                      if (value != null) {
                        setState(() => _installationCategory = value);
                      }
                    }
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _compactLabel(String label, bool enabled) => Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 9.5,
      fontWeight: FontWeight.w600,
      color: enabled ? AppColors.textPrimary : AppColors.textSecondary,
    ),
  );
}
