import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/project.dart';
import 'project_repository.dart';

/// Local implementation of ProjectRepository using SharedPreferences
/// This will be replaced by Firebase implementation later
class LocalProjectRepository implements ProjectRepository {
  static const String _projectsKey = 'projects_data';
  static const String _counterKey = 'project_counter';

  List<Project>? _cachedProjects;
  final _projectsController = StreamController<List<Project>>.broadcast();
  final _uuid = const Uuid();

  @override
  Future<List<Project>> listProjects() async {
    if (_cachedProjects != null) {
      return List.from(_cachedProjects!);
    }

    final prefs = await SharedPreferences.getInstance();
    final projectsJson = prefs.getString(_projectsKey);

    if (projectsJson == null) {
      _cachedProjects = [];
      return [];
    }

    final List<dynamic> projectsList = json.decode(projectsJson);
    _cachedProjects = projectsList
        .map((json) => Project.fromJson(json as Map<String, dynamic>))
        .map((p) => _backfillProjectKey(p)) // Ensure projectKey exists
        .toList();

    return List.from(_cachedProjects!);
  }

  /// Backfill projectKey for old projects
  Project _backfillProjectKey(Project p) {
    if (p.projectKey == null) {
      return p.copyWith(projectKey: _uuid.v4());
    }
    return p;
  }

  @override
  Future<Project?> getProjectById(String id) async {
    final projects = await listProjects();
    try {
      return projects.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<Project?> getProjectByKey(String projectKey) async {
    final projects = await listProjects();
    try {
      return projects.firstWhere((p) => p.projectKey == projectKey);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<Project> createProject(Project project) async {
    final projects = await listProjects();

    // Ensure unique ID
    if (projects.any((p) => p.id == project.id)) {
      throw Exception('Project with ID ${project.id} already exists');
    }

    // Ensure projectKey exists
    final projectToSave = project.projectKey == null
        ? project.copyWith(projectKey: _uuid.v4())
        : project;

    projects.add(projectToSave);
    await _saveProjects(projects);

    return projectToSave;
  }

  @override
  Future<Project> updateProject(Project project) async {
    final projects = await listProjects();
    final index = projects.indexWhere((p) => p.id == project.id);

    if (index == -1) {
      throw Exception('Project not found');
    }

    projects[index] = project;
    await _saveProjects(projects);

    return project;
  }

  @override
  Future<Project> updateProjectWithVersion({
    required Project before,
    required Project after,
    required String userUid,
  }) async {
    final projects = await listProjects();
    final index = projects.indexWhere((p) => p.id == before.id);

    if (index == -1) {
      throw Exception('Project not found');
    }

    final current = projects[index];

    // Check version conflict
    if (current.version != null &&
        before.version != null &&
        current.version != before.version) {
      throw Exception('Version conflict: project was modified by another user');
    }

    // Increment version and set metadata
    final updated = after.copyWith(
      version: (current.version ?? 0) + 1,
      updatedBy: userUid,
      updatedAt: DateTime.now(),
    );

    projects[index] = updated;
    await _saveProjects(projects);

    return updated;
  }

  @override
  Future<void> deleteProject(String id) async {
    final projects = await listProjects();
    projects.removeWhere((p) => p.id == id);
    await _saveProjects(projects);
  }

  @override
  Future<String> generateProjectId(DateTime assignedOn) async {
    final prefs = await SharedPreferences.getInstance();
    final year = assignedOn.year % 100; // Last 2 digits

    // Get counter for this year
    final yearKey = '${_counterKey}_$year';
    int counter = prefs.getInt(yearKey) ?? 0;
    counter++;

    // Save counter
    await prefs.setInt(yearKey, counter);

    // Format: PW + YY + NNN + -A
    final counterStr = counter.toString().padLeft(3, '0');
    return 'PW$year$counterStr-A';
  }

  @override
  Stream<List<Project>> watchProjects() {
    // Load initial data
    listProjects().then((projects) {
      _projectsController.add(projects);
    });

    return _projectsController.stream;
  }

  @override
  Stream<Project?> watchProjectByKey(String projectKey) {
    return watchProjects().map((projects) {
      try {
        return projects.firstWhere((p) => p.projectKey == projectKey);
      } catch (e) {
        return null;
      }
    });
  }

  @override
  Future<List<Project>> listProjectsPaged({
    int limit = 50,
    String? startAfter,
  }) async {
    final allProjects = await listProjects();

    if (startAfter == null) {
      return allProjects.take(limit).toList();
    }

    final startIndex = allProjects.indexWhere((p) => p.id == startAfter);
    if (startIndex == -1) {
      return [];
    }

    return allProjects.skip(startIndex + 1).take(limit).toList();
  }

  Future<void> _saveProjects(List<Project> projects) async {
    _cachedProjects = projects;
    final prefs = await SharedPreferences.getInstance();
    final projectsJson = json.encode(projects.map((p) => p.toJson()).toList());
    await prefs.setString(_projectsKey, projectsJson);

    // Notify stream listeners
    _projectsController.add(List.from(projects));
  }

  /// Clear all projects (for testing)
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_projectsKey);
    _cachedProjects = null;
    _projectsController.add([]);
  }

  void dispose() {
    _projectsController.close();
  }
}
