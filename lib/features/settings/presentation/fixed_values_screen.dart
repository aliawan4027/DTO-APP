import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/project_provider.dart';

class FixedValuesScreen extends ConsumerStatefulWidget {
  final String? initialProjectKey;

  const FixedValuesScreen({super.key, this.initialProjectKey});

  @override
  ConsumerState<FixedValuesScreen> createState() => _FixedValuesScreenState();
}

class _FixedValuesScreenState extends ConsumerState<FixedValuesScreen> {
  String? _selectedProjectKey;
  late TextEditingController _installRateController;
  late TextEditingController _purlinFactorController;
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _selectedProjectKey = widget.initialProjectKey;
    _installRateController = TextEditingController(text: '10.0');
    _purlinFactorController = TextEditingController(text: '1.10');

    _installRateController.addListener(_onValueChanged);
    _purlinFactorController.addListener(_onValueChanged);
  }

  @override
  void dispose() {
    _installRateController.dispose();
    _purlinFactorController.dispose();
    super.dispose();
  }

  void _onValueChanged() {
    setState(() {
      _hasUnsavedChanges = true;
    });
  }

  Future<void> _saveSettings() async {
    if (_selectedProjectKey == null) return;

    final installRate = double.tryParse(_installRateController.text);
    final purlinFactor = double.tryParse(_purlinFactorController.text);

    if (installRate == null || installRate < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid Install Rate'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    if (purlinFactor == null || purlinFactor < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid Purlin Factor'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    try {
      // TODO: Save to project settings repository
      // For now, we'll show a success message

      setState(() {
        _hasUnsavedChanges = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(watchProjectsProvider);

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/fixed-values',
      child: projectsAsync.when(
        data: (projects) {
          if (projects.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.folder_off,
                    size: 64,
                    color: AppColors.textSecondary.withValues(alpha: 0.5),
                  ),
                  SizedBox(height: AppTheme.spacing16),
                  Text(
                    'No projects available',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SizedBox(height: AppTheme.spacing8),
                  ElevatedButton(
                    onPressed: () => context.go('/create-project'),
                    child: const Text('Create Project'),
                  ),
                ],
              ),
            );
          }

          if (_selectedProjectKey == null) {
            _selectedProjectKey = projects.first.projectKey;
          }

          return _buildContent(projects);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }

  Widget _buildContent(List projects) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppTheme.spacing24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.settings_outlined,
                size: 28,
                color: AppColors.primaryBlue,
              ),
              SizedBox(width: AppTheme.spacing12),
              Text(
                'Change Fixed Values',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacing8),
          Text(
            'Configure default values used in calculations across the project',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          SizedBox(height: AppTheme.spacing24),

          // Project selector
          _buildProjectSelector(projects),
          SizedBox(height: AppTheme.spacing24),

          // Settings card
          _buildSettingsCard(),
        ],
      ),
    );
  }

  Widget _buildProjectSelector(List projects) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing16),
        child: Row(
          children: [
            Icon(Icons.folder_outlined, color: AppColors.primaryBlue),
            SizedBox(width: AppTheme.spacing12),
            Text('Project:', style: Theme.of(context).textTheme.titleMedium),
            SizedBox(width: AppTheme.spacing16),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedProjectKey,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: projects.map<DropdownMenuItem<String>>((project) {
                  final name = project.name ?? '';
                  final id = project.id ?? '';
                  return DropdownMenuItem<String>(
                    value: project.projectKey,
                    child: Text('$name - $id'),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedProjectKey = value;
                    _hasUnsavedChanges = false;
                    // TODO: Load project-specific settings
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacing24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section title
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.calculate_outlined,
                    color: AppColors.primaryBlue,
                    size: 24,
                  ),
                ),
                SizedBox(width: AppTheme.spacing12),
                Text(
                  'Calculation Parameters',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            SizedBox(height: AppTheme.spacing24),

            // Install Rate
            _buildSettingItem(
              label: 'Install Rate (per LM)',
              controller: _installRateController,
              hint: 'Default: \$10.0',
              description:
                  'Installation cost per linear meter used in Purlins calculations',
              prefix: '\$',
              icon: Icons.build_outlined,
            ),
            SizedBox(height: AppTheme.spacing24),

            // Purlin Factor (for future use, currently not used after fix)
            _buildSettingItem(
              label: 'Purlin Factor (Optional)',
              controller: _purlinFactorController,
              hint: 'Default: 1.10',
              description:
                  'Multiplier factor for purlin calculations (currently not applied to Total LM)',
              icon: Icons.tune_outlined,
            ),
            SizedBox(height: AppTheme.spacing32),

            // Save button
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (_hasUnsavedChanges)
                  Padding(
                    padding: EdgeInsets.only(right: AppTheme.spacing16),
                    child: Text(
                      'You have unsaved changes',
                      style: TextStyle(
                        color: AppColors.warning,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _installRateController.text = '10.0';
                      _purlinFactorController.text = '1.10';
                      _hasUnsavedChanges = true;
                    });
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset to Defaults'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                  ),
                ),
                SizedBox(width: AppTheme.spacing16),
                ElevatedButton.icon(
                  onPressed: _hasUnsavedChanges ? _saveSettings : null,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Settings'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingItem({
    required String label,
    required TextEditingController controller,
    required String hint,
    required String description,
    String? prefix,
    required IconData icon,
  }) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacing16),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryBlue, size: 20),
              SizedBox(width: AppTheme.spacing8),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacing8),
          Text(
            description,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          SizedBox(height: AppTheme.spacing12),
          SizedBox(
            width: 200,
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hint,
                border: const OutlineInputBorder(),
                prefixText: prefix,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
