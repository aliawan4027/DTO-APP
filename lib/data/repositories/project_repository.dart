import '../models/project.dart';

/// Abstract repository for project data operations
/// Firebase implementation will replace LocalProjectRepository later
abstract class ProjectRepository {
  /// Get all projects
  Future<List<Project>> listProjects();

  /// Get a project by ID
  Future<Project?> getProjectById(String id);

  /// Get a project by projectKey (new for Project Details)
  Future<Project?> getProjectByKey(String projectKey);

  /// Create a new project
  Future<Project> createProject(Project project);

  /// Update an existing project
  Future<Project> updateProject(Project project);

  /// Update project with optimistic concurrency check (new for Project Details)
  /// Returns updated project or throws if version conflict
  Future<Project> updateProjectWithVersion({
    required Project before,
    required Project after,
    required String userUid,
  });

  /// Delete a project
  Future<void> deleteProject(String id);

  /// Get the next project ID
  Future<String> generateProjectId(DateTime assignedOn);

  /// Stream of all projects (for real-time updates)
  Stream<List<Project>> watchProjects();

  /// Watch a single project by projectKey (new for Project Details)
  Stream<Project?> watchProjectByKey(String projectKey);

  /// Paginated list for large datasets (new for Project Details)
  Future<List<Project>> listProjectsPaged({int limit = 50, String? startAfter});
}
