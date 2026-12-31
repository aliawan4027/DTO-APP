import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../steel/presentation/widgets/cost_matrix_variables_panel.dart';
import '../../steel/presentation/widgets/project_rate_config.dart';
import '../../steel/presentation/widgets/project_selector.dart';
import 'widgets/purlin_install_rate_config.dart';

class ProjectVariablesScreen extends StatefulWidget {
  final String? initialProjectKey;

  const ProjectVariablesScreen({super.key, this.initialProjectKey});

  @override
  State<ProjectVariablesScreen> createState() => _ProjectVariablesScreenState();
}

class _ProjectVariablesScreenState extends State<ProjectVariablesScreen> {
  String? _selectedProjectKey;

  @override
  void initState() {
    super.initState();
    _selectedProjectKey = widget.initialProjectKey;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/project-variables',
      disableScroll: true,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Responsive.padding(screenWidth)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Set Project Variables',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Set the rates and factors used by the steel and purlin calculators.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 520,
              child: ProjectSelector(
                selectedProjectKey: _selectedProjectKey,
                onProjectSelected: (projectKey) {
                  setState(() => _selectedProjectKey = projectKey);
                },
              ),
            ),
            const SizedBox(height: 18),
            if (_selectedProjectKey == null)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Select a project to configure its variables.'),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1260
                      ? 3
                      : constraints.maxWidth >= 760
                      ? 2
                      : 1;
                  const gap = 14.0;
                  final panelWidth =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    crossAxisAlignment: WrapCrossAlignment.start,
                    children: [
                      SizedBox(
                        width: panelWidth,
                        child: ProjectRateConfig(
                          key: ValueKey('steel-rates-$_selectedProjectKey'),
                          projectKey: _selectedProjectKey!,
                        ),
                      ),
                      SizedBox(
                        width: panelWidth,
                        child: PurlinInstallRateConfig(
                          key: ValueKey('purlin-rate-$_selectedProjectKey'),
                          projectKey: _selectedProjectKey!,
                        ),
                      ),
                      SizedBox(
                        width: panelWidth,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Cost Matrix Results',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 10),
                                CostMatrixVariablesPanel(
                                  key: ValueKey(
                                    'cost-matrix-$_selectedProjectKey',
                                  ),
                                  projectKey: _selectedProjectKey!,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
