import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/project.dart';
import 'repositories_provider.dart';

/// Provider for watching all projects (stream)
final watchProjectsProvider = StreamProvider<List<Project>>((ref) {
  final repository = ref.watch(projectRepositoryProvider);
  return repository.watchProjects();
});
