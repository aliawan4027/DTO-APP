import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/active_project_workspace_provider.dart';
import '../../../../core/providers/auth_provider.dart';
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
    if (widget.selectedProjectKey != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted) {
          try {
            await _activateProject(widget.selectedProjectKey!);
          } catch (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Could not open the project workspace. Please retry.',
                  ),
                ),
              );
            }
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(watchProjectsProvider);
    final user = ref.watch(effectiveCurrentUserProvider).valueOrNull;
    final workspaceKey = user == null || user.isAdmin
        ? null
        : ref.watch(activeProjectWorkspaceProvider(user.id)).valueOrNull;

    return projectsAsync.when(
      data: (projects) {
        final availableProjects = workspaceKey == null
            ? projects
            : projects
                  .where(
                    (project) =>
                        (project.projectKey ?? project.id) == workspaceKey,
                  )
                  .toList();
        final effectiveProjectKey = workspaceKey ?? widget.selectedProjectKey;
        // Find currently selected project
        if (effectiveProjectKey != null &&
            (_selectedProject == null ||
                (_selectedProject!.projectKey ?? _selectedProject!.id) !=
                    effectiveProjectKey)) {
          _selectedProject = availableProjects.cast<Project?>().firstWhere(
            (p) => (p?.projectKey ?? p?.id) == effectiveProjectKey,
            orElse: () => null,
          );
          if (_selectedProject != null) {
            _controller.text = _displayProject(_selectedProject!);
          }
        }

        if (workspaceKey != null) {
          return TextField(
            controller: _controller,
            readOnly: true,
            decoration: InputDecoration(
              labelText: widget.showFieldLabel ? 'Project' : null,
              prefixIcon: const Icon(Icons.lock_outline, size: 18),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusInput),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacing12,
                vertical: AppTheme.spacing12,
              ),
            ),
          );
        }

        return Autocomplete<Project>(
          initialValue: TextEditingValue(text: _controller.text),
          displayStringForOption: _displayProject,
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.isEmpty) {
              return availableProjects;
            }
            final searchLower = textEditingValue.text.toLowerCase();
            return availableProjects.where((project) {
              final displayText = '${project.displayId} ${project.name}'
                  .toLowerCase();
              return displayText.contains(searchLower);
            });
          },
          onSelected: (Project selection) async {
            if (selection.projectKey != null) {
              final user = ref.read(effectiveCurrentUserProvider).valueOrNull;
              if (user != null && !user.isAdmin) {
                final activeKey = ref
                    .read(activeProjectWorkspaceProvider(user.id))
                    .valueOrNull;
                if (activeKey != null && activeKey != selection.projectKey)
                  return;
              }
              bool activated;
              try {
                activated = await _activateProject(selection.projectKey!);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Could not open the project workspace. Please retry.',
                      ),
                    ),
                  );
                }
                return;
              }
              if (!activated || !context.mounted) return;
              widget.onProjectSelected(selection.projectKey!);
              setState(() {
                _selectedProject = selection;
              });
              final path = GoRouterState.of(context).uri.path;
              context.go(
                '$path?projectKey=${Uri.encodeQueryComponent(selection.projectKey!)}',
              );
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

  Future<bool> _activateProject(String projectKey) async {
    final user = ref.read(effectiveCurrentUserProvider).valueOrNull;
    if (user == null || user.isAdmin) return true;
    if (ref.read(activeProjectWorkspaceProvider(user.id)).valueOrNull ==
        projectKey) {
      return true;
    }
    return ref
        .read(activeProjectWorkspaceProvider(user.id).notifier)
        .open(projectKey);
  }

  String _displayProject(Project project) => widget.includeDisplayId
      ? '${project.displayId} . ${project.name}'
      : project.name;
}
