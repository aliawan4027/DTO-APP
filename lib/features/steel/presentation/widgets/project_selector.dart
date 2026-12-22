import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../data/models/project.dart';

class ProjectSelector extends ConsumerStatefulWidget {
  final String? selectedProjectKey;
  final Function(String) onProjectSelected;
  final bool includeDisplayId;
  final bool showFieldLabel;

  const ProjectSelector({
    super.key,
    required this.selectedProjectKey,
    required this.onProjectSelected,
    this.includeDisplayId = true,
    this.showFieldLabel = true,
  });

  @override
  ConsumerState<ProjectSelector> createState() => _ProjectSelectorState();
}

class _ProjectSelectorState extends ConsumerState<ProjectSelector> {
  late TextEditingController _controller;
  Project? _selectedProject;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(watchProjectsProvider);

    return projectsAsync.when(
      data: (projects) {
        // Find currently selected project
        if (widget.selectedProjectKey != null && _selectedProject == null) {
          _selectedProject = projects.cast<Project?>().firstWhere(
            (p) => p?.projectKey == widget.selectedProjectKey,
            orElse: () => null,
          );
          if (_selectedProject != null) {
            _controller.text = _displayProject(_selectedProject!);
          }
        }

        return Autocomplete<Project>(
          initialValue: TextEditingValue(text: _controller.text),
          displayStringForOption: _displayProject,
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.isEmpty) {
              return projects;
            }
            final searchLower = textEditingValue.text.toLowerCase();
            return projects.where((project) {
              final displayText = '${project.displayId} ${project.name}'
                  .toLowerCase();
              return displayText.contains(searchLower);
            });
          },
          onSelected: (Project selection) {
            if (selection.projectKey != null) {
              setState(() {
                _selectedProject = selection;
              });
              widget.onProjectSelected(selection.projectKey!);
            }
          },
          fieldViewBuilder: (context, fieldController, focusNode, onSubmit) {
            // Initialize with current selected project display text
            if (_controller.text.isNotEmpty && fieldController.text.isEmpty) {
              fieldController.text = _controller.text;
            }

            return TextField(
              controller: fieldController,
              focusNode: focusNode,
              decoration: InputDecoration(
                labelText: widget.showFieldLabel ? 'Project' : null,
                hintText: 'Search projects...',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppTheme.spacing12,
                  vertical: AppTheme.spacing12,
                ),
                suffixIcon: const Icon(Icons.search),
              ),
              onSubmitted: (_) => onSubmit(),
            );
          },
        );
      },
      loading: () => TextField(
        enabled: false,
        decoration: InputDecoration(
          labelText: widget.showFieldLabel ? 'Project' : null,
          hintText: 'Loading...',
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusInput),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppTheme.spacing12,
            vertical: AppTheme.spacing12,
          ),
        ),
      ),
      error: (err, st) => Text('Error loading projects: $err'),
    );
  }

  String _displayProject(Project project) => widget.includeDisplayId
      ? '${project.displayId} . ${project.name}'
      : project.name;
}
