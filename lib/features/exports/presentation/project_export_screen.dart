import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/providers/project_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/page_heading.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../data/models/project.dart';
import '../data/export_report_data.dart';
import '../data/project_export_writer.dart';

enum ProjectExportFormat { excel, pdf }

class ProjectExportScreen extends ConsumerStatefulWidget {
  final ProjectExportFormat format;

  const ProjectExportScreen({super.key, required this.format});

  @override
  ConsumerState<ProjectExportScreen> createState() =>
      _ProjectExportScreenState();
}

class _ProjectExportScreenState extends ConsumerState<ProjectExportScreen> {
  static const _allProjects = '__all_projects__';
  String _selectedProject = _allProjects;
  Set<ExportSection> _selectedSections = Set.of(ExportSection.values);
  bool _exporting = false;

  bool get _isExcel => widget.format == ProjectExportFormat.excel;
  String get _title => _isExcel ? 'Export Excel' : 'Export PDF';
  String get _extension => _isExcel ? 'xlsx' : 'pdf';
  String get _route => _isExcel ? '/export-excel' : '/export-pdf';

  static const _sectionOptions = <({ExportSection section, IconData icon})>[
    (section: ExportSection.overview, icon: Icons.analytics_outlined),
    (section: ExportSection.projectCostSummary, icon: Icons.summarize_outlined),
    (
      section: ExportSection.projectTonnage,
      icon: Icons.precision_manufacturing_outlined,
    ),
    (section: ExportSection.purlins, icon: Icons.view_week_outlined),
    (
      section: ExportSection.additionalItems,
      icon: Icons.playlist_add_check_outlined,
    ),
    (section: ExportSection.extraCosts, icon: Icons.request_quote_outlined),
  ];

  String _sectionLabel(ExportSection section) => switch (section) {
    ExportSection.overview => 'Overview',
    ExportSection.projectCostSummary => 'Project Cost Summary',
    ExportSection.projectTonnage => 'Project Tonnage',
    ExportSection.purlins => 'Purlins',
    ExportSection.additionalItems => 'Additional Items',
    ExportSection.extraCosts => 'Extra Costs',
  };

  void _setSectionSelected(ExportSection section, bool selected) {
    setState(() {
      if (selected) {
        _selectedSections.add(section);
      } else {
        _selectedSections.remove(section);
      }
    });
  }

  Future<void> _export() async {
    if (_exporting) return;
    if (_selectedSections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one report section.')),
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      final report = await ExportReportData.load(
        ref,
        projectKey: _selectedProject == _allProjects ? null : _selectedProject,
        includeSummary: _selectedSections.contains(
          ExportSection.projectCostSummary,
        ),
      );
      if (report.projects.isEmpty) {
        throw StateError('There are no projects available to export.');
      }

      final date = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
      final scopeName = report.projects.length == 1
          ? report.projects.single.project.id.replaceAll(
              RegExp(r'[^A-Za-z0-9_-]'),
              '-',
            )
          : 'overall';
      final fileName = 'pw-tender-$scopeName-$date.$_extension';
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save $_title',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: [_extension],
      );
      if (savePath == null) return;

      final Uint8List bytes = _isExcel
          ? Uint8List.fromList(
              ProjectExportWriter.excelBytes(
                report,
                sections: _selectedSections,
              ),
            )
          : Uint8List.fromList(
              ProjectExportWriter.pdfText(
                report,
                sections: _selectedSections,
              ).codeUnits,
            );
      await File(savePath).writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved ${report.projects.length} project(s) to $savePath',
          ),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Bad state: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(watchProjectsProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final contentMaxWidth = screenWidth >= 1920
        ? 1480.0
        : screenWidth >= 1440
        ? 1120.0
        : 900.0;
    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: _route,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'Project reports',
            title: _title,
            subtitle: _isExcel
                ? 'Create a formatted workbook with a separate sheet for each cost schedule.'
                : 'Create a formatted PDF report with separate sections for each cost schedule.',
          ),
          const SizedBox(height: 24),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: contentMaxWidth),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: projectsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _ErrorPanel(message: error.toString()),
                  data: (projects) => _buildExportOptions(projects),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportOptions(List<Project> projects) {
    final selected = projects.where((project) {
      return (project.projectKey ?? project.id) == _selectedProject;
    }).firstOrNull;
    final selectedCount = _selectedProject == _allProjects
        ? projects.length
        : (selected == null ? 0 : 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _isExcel
                    ? Icons.table_chart_outlined
                    : Icons.picture_as_pdf_outlined,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose export scope',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Export all projects or select one project.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        DropdownButtonFormField<String>(
          initialValue: _selectedProject,
          decoration: const InputDecoration(
            labelText: 'Projects to include',
            prefixIcon: Icon(Icons.folder_open_outlined),
            border: OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(
              value: _allProjects,
              child: Text('Overall - all ${projects.length} projects'),
            ),
            for (final project in projects)
              DropdownMenuItem(
                value: project.projectKey ?? project.id,
                child: Text('${project.id} - ${project.name}'),
              ),
          ],
          onChanged: _exporting
              ? null
              : (value) =>
                    setState(() => _selectedProject = value ?? _allProjects),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Sections to include',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(
              onPressed: _exporting
                  ? null
                  : () => setState(() {
                      _selectedSections = Set.of(ExportSection.values);
                    }),
              child: const Text('Select all'),
            ),
            TextButton(
              onPressed: _exporting
                  ? null
                  : () => setState(() => _selectedSections.clear()),
              child: const Text('Clear'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in _sectionOptions)
              _IncludedSection(
                icon: option.icon,
                label: _sectionLabel(option.section),
                selected: _selectedSections.contains(option.section),
                enabled: !_exporting,
                onSelected: (selected) =>
                    _setSectionSelected(option.section, selected),
              ),
          ],
        ),
        const SizedBox(height: 22),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.hoverBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  selectedCount == 0
                      ? 'No project is selected.'
                      : _selectedSections.isEmpty
                      ? 'Choose at least one section to include in the report.'
                      : '$selectedCount project${selectedCount == 1 ? '' : 's'} and ${_selectedSections.length} section${_selectedSections.length == 1 ? '' : 's'} will be included. Rates and totals are calculated from saved project entries.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed:
                selectedCount == 0 || _selectedSections.isEmpty || _exporting
                ? null
                : _export,
            icon: _exporting
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    _isExcel
                        ? Icons.download_outlined
                        : Icons.picture_as_pdf_outlined,
                  ),
            label: Text(
              _exporting
                  ? 'Preparing report…'
                  : 'Export $_extension'.toUpperCase(),
            ),
          ),
        ),
      ],
    );
  }
}

class _IncludedSection extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool enabled;
  final ValueChanged<bool> onSelected;

  const _IncludedSection({
    required this.icon,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => FilterChip(
    avatar: Icon(icon, size: 16, color: AppColors.primaryBlue),
    label: Text(label),
    selected: selected,
    showCheckmark: true,
    onSelected: enabled ? onSelected : null,
    selectedColor: AppColors.tableHeader,
    side: const BorderSide(color: AppColors.border),
  );
}

class _ErrorPanel extends StatelessWidget {
  final String message;

  const _ErrorPanel({required this.message});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Row(
      children: [
        const Icon(Icons.error_outline, color: AppColors.danger),
        const SizedBox(width: 12),
        Expanded(child: Text('Could not load projects: $message')),
      ],
    ),
  );
}
