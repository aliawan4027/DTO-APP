import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../../core/providers/projects_provider.dart'
    show projectsListProvider;
import '../../../core/providers/repository_providers.dart';
import '../../../core/providers/additional_item_providers.dart';
import '../../../core/providers/extra_cost_providers.dart';
import '../../../core/providers/purlin_providers.dart';
import '../../../core/providers/steel_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/activity_log.dart';
import '../../../data/models/project.dart';
import '../../../data/models/project_revision.dart';
import '../providers/project_details_providers.dart';

class ProjectRevisionDialog extends ConsumerStatefulWidget {
  final Project project;

  const ProjectRevisionDialog({super.key, required this.project});

  @override
  ConsumerState<ProjectRevisionDialog> createState() =>
      _ProjectRevisionDialogState();
}

class _ProjectRevisionDialogState extends ConsumerState<ProjectRevisionDialog> {
  late Project _currentProject;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final projectKey = widget.project.projectKey;
    _currentProject = widget.project.copyWith(
      projectKey: projectKey == null || projectKey.isEmpty
          ? widget.project.id
          : projectKey,
    );
  }

  String get _projectKey => _currentProject.projectKey ?? _currentProject.id;

  @override
  Widget build(BuildContext context) {
    final revisionsAsync = ref.watch(projectRevisionsProvider(_projectKey));
    final hasRevisions = revisionsAsync.valueOrNull?.isNotEmpty ?? false;
    return AlertDialog(
      title: Text('Revisions · ${_currentProject.baseId}'),
      content: SizedBox(
        width: 560,
        height: 420,
        child: revisionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text('Could not load revisions: $error'),
          data: (revisions) {
            if (revisions.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No revisions have been saved yet. Save the current project and calculator entries as revision A to start the revision history.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            ProjectRevision? accepted;
            for (final revision in revisions) {
              if (revision.isCurrent) accepted = revision;
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Accepted revision: ${accepted?.displayId ?? _currentProject.displayId}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: revisions.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) =>
                        _revisionTile(revisions[index]),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Save the current steel, purlin, additional item and extra cost entries as the next revision. Selecting a previous revision restores its saved calculator data.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _createNextRevision,
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add),
          label: Text(
            hasRevisions
                ? 'Save as next revision'
                : 'Save current data as Rev A',
          ),
        ),
      ],
    );
  }

  Widget _revisionTile(ProjectRevision revision) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: revision.isCurrent
            ? AppColors.success.withValues(alpha: 0.12)
            : AppColors.primaryBlue.withValues(alpha: 0.1),
        child: Text(
          revision.revision,
          style: TextStyle(
            color: revision.isCurrent
                ? AppColors.success
                : AppColors.primaryBlue,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(
        revision.displayId,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text('${revision.editorName} · ${_dateTime(revision.savedAt)}'),
      trailing: revision.isCurrent
          ? const Chip(
              label: Text('Accepted'),
              visualDensity: VisualDensity.compact,
            )
          : TextButton(
              onPressed: _busy ? null : () => _acceptRevision(revision),
              child: const Text('Accept'),
            ),
    );
  }

  String _dateTime(DateTime value) {
    final local = value.toLocal();
    final date =
        '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }

  Future<void> _saveBaselineRevision() async {
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final user = ref.read(effectiveCurrentUserProvider).valueOrNull;
      final letter = _currentProject.revisionLetter;
      final displayId = '${_currentProject.baseId}-$letter';
      final revisions = ref.read(revisionRepositoryProvider);
      final snapshot = await revisions.captureSnapshot(
        projectKey: _projectKey,
        projectData: _currentProject.toJson(),
      );
      await revisions.createRevision(
        projectKey: _projectKey,
        revision: letter,
        displayId: displayId,
        editedBy: user?.id ?? 'unknown',
        editorName: user?.fullName ?? user?.username ?? 'Unknown user',
        localPrice: _currentProject.localPrice ?? 0,
        osPrice: _currentProject.osPrice ?? 0,
        hrs: _currentProject.hrs ?? 0,
        crs: _currentProject.crs ?? 0,
        ratePerTon: _currentProject.ratePerTon ?? 0,
        zp: _currentProject.zp ?? 0,
        hdg: _currentProject.hdg ?? 0,
        changes: const {'baseline': 'Initial calculator snapshot'},
        snapshot: snapshot,
      );
      final initialized = _currentProject.copyWith(
        projectKey: _projectKey,
        revision: letter,
        acceptedRevision: letter,
      );
      final saved = await ref
          .read(projectRepositoryProvider)
          .updateProjectWithVersion(
            before: _currentProject,
            after: initialized,
            userUid: user?.id ?? 'unknown',
          );
      await revisions.setAcceptedRevision(_projectKey, letter);
      _currentProject = saved;
      await _logRevision(
        ActivityAction.revisionCreated,
        'Created baseline revision $displayId with the current project and calculator data.',
      );
      ref.invalidate(projectsStreamProvider);
      ref.invalidate(projectsListProvider);
      ref.invalidate(projectRevisionsProvider(_projectKey));
      _invalidateCalculatorRows();
    } catch (error) {
      if (mounted) _showError('Could not save the first revision: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createNextRevision() async {
    setState(() => _busy = true);
    try {
      final revisionsRepo = ref.read(revisionRepositoryProvider);
      final revisions = await revisionsRepo.listRevisions(_projectKey);
      if (revisions.isEmpty) {
        await _saveBaselineRevision();
        return;
      }
      revisions.sort((a, b) => a.revision.compareTo(b.revision));
      final letter = revisionsRepo.getNextRevision(revisions.last.revision);
      final displayId = '${_currentProject.baseId}-$letter';
      final user = ref.read(effectiveCurrentUserProvider).valueOrNull;
      final snapshot = await revisionsRepo.captureSnapshot(
        projectKey: _projectKey,
        projectData: _currentProject.toJson(),
      );
      final created = await revisionsRepo.createRevision(
        projectKey: _projectKey,
        revision: letter,
        displayId: displayId,
        editedBy: user?.id ?? 'unknown',
        editorName: user?.fullName ?? user?.username ?? 'Unknown user',
        localPrice: _currentProject.localPrice ?? 0,
        osPrice: _currentProject.osPrice ?? 0,
        hrs: _currentProject.hrs ?? 0,
        crs: _currentProject.crs ?? 0,
        ratePerTon: _currentProject.ratePerTon ?? 0,
        zp: _currentProject.zp ?? 0,
        hdg: _currentProject.hdg ?? 0,
        changes: {
          'projectId': {'old': _currentProject.displayId, 'new': displayId},
          'calculatorEntries':
              'Current calculator rows saved as revision $letter',
        },
        snapshot: snapshot,
      );
      final before = _currentProject;
      final saved = await ref
          .read(projectRepositoryProvider)
          .updateProjectWithVersion(
            before: before,
            after: before.copyWith(
              id: displayId,
              revision: letter,
              acceptedRevision: letter,
            ),
            userUid: user?.id ?? 'unknown',
          );
      await revisionsRepo.setAcceptedRevision(_projectKey, letter);
      _currentProject = saved;
      await _logRevision(
        ActivityAction.revisionCreated,
        'Created and accepted revision ${created.displayId}. Current calculator data was saved with this revision.',
        changes: created.changes,
      );
      ref.invalidate(projectsStreamProvider);
      ref.invalidate(projectsListProvider);
      ref.invalidate(projectRevisionsProvider(_projectKey));
      _invalidateCalculatorRows();
    } catch (error) {
      if (mounted) _showError('Could not create the revision: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _acceptRevision(ProjectRevision revision) async {
    setState(() => _busy = true);
    try {
      final revisionsRepo = ref.read(revisionRepositoryProvider);
      final savedRevision = await revisionsRepo.getRevision(
        _projectKey,
        revision.revision,
      );
      if (savedRevision == null) {
        throw StateError('Revision ${revision.displayId} could not be found.');
      }
      await revisionsRepo.restoreSnapshot(_projectKey, savedRevision.snapshot);
      final projectData = Map<String, dynamic>.from(
        savedRevision.snapshot['project'] as Map? ?? const {},
      );
      final snapshotProject = projectData.isEmpty
          ? _currentProject
          : Project.fromJson(projectData);
      final before = _currentProject;
      final accepted = snapshotProject.copyWith(
        id: savedRevision.displayId,
        projectKey: _projectKey,
        revision: savedRevision.revision,
        acceptedRevision: savedRevision.revision,
        version: before.version,
      );
      final user = ref.read(effectiveCurrentUserProvider).valueOrNull;
      final saved = await ref
          .read(projectRepositoryProvider)
          .updateProjectWithVersion(
            before: before,
            after: accepted,
            userUid: user?.id ?? 'unknown',
          );
      await revisionsRepo.setAcceptedRevision(
        _projectKey,
        savedRevision.revision,
      );
      _currentProject = saved;
      await _logRevision(
        ActivityAction.revisionAccepted,
        'Accepted ${savedRevision.displayId}; its saved calculator data is active in the calculation pages.',
      );
      ref.invalidate(projectsStreamProvider);
      ref.invalidate(projectsListProvider);
      ref.invalidate(projectRevisionsProvider(_projectKey));
      _invalidateCalculatorRows();
    } catch (error) {
      if (mounted) _showError('Could not accept ${revision.displayId}: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _invalidateCalculatorRows() {
    ref.invalidate(steelRowsProvider(_projectKey));
    ref.invalidate(purlinRowsProvider(_projectKey));
    ref.invalidate(additionalItemRowsProvider(_projectKey));
    ref.invalidate(extraCostRowsProvider(_projectKey));
  }

  Future<void> _logRevision(
    ActivityAction action,
    String description, {
    Map<String, dynamic>? changes,
  }) async {
    await ref
        .read(activityLogControllerProvider.notifier)
        .logAction(
          action: action,
          description: description,
          projectKey: _projectKey,
          projectName: _currentProject.name,
          changes: changes,
        );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }
}
