import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/project.dart';
import '../../data/repositories/project_repository.dart';
import 'repositories_provider.dart';

/// Provider for all projects list
final projectsListProvider = FutureProvider<List<Project>>((ref) async {
  final repository = ref.watch(projectRepositoryProvider);
  // No seeding — dashboard starts empty
  return repository.listProjects();
});

/// Provider for projects stream (real-time updates)
final projectsStreamProvider = StreamProvider<List<Project>>((ref) {
  final repository = ref.watch(projectRepositoryProvider);
  return repository.watchProjects();
});

/// Provider for creating/updating projects
final projectsControllerProvider = Provider((ref) {
  final repository = ref.watch(projectRepositoryProvider);
  return ProjectsController(repository, ref);
});

class ProjectsController {
  final ProjectRepository _repository;
  final Ref _ref;

  ProjectsController(this._repository, this._ref);

  Future<Project> createProject(Project project) async {
    final created = await _repository.createProject(project);

    // Invalidate cache to refresh UI
    _ref.invalidate(projectsListProvider);

    return created;
  }

  Future<Project> updateProject(Project project) async {
    final updated = await _repository.updateProject(project);

    // Invalidate cache to refresh UI
    _ref.invalidate(projectsListProvider);

    return updated;
  }

  Future<void> deleteProject(String id) async {
    await _repository.deleteProject(id);

    // Invalidate cache to refresh UI
    _ref.invalidate(projectsListProvider);
  }

  Future<String> generateProjectId(DateTime assignedOn) async {
    return _repository.generateProjectId(assignedOn);
  }
}
