import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/project_provider.dart';
import '../../../../core/providers/repositories_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/project.dart';

class PurlinInstallRateConfig extends ConsumerStatefulWidget {
  final String projectKey;

  const PurlinInstallRateConfig({super.key, required this.projectKey});

  @override
  ConsumerState<PurlinInstallRateConfig> createState() =>
      _PurlinInstallRateConfigState();
}

class _PurlinInstallRateConfigState
    extends ConsumerState<PurlinInstallRateConfig> {
  final _controller = TextEditingController();
  final _factorController = TextEditingController();
  bool _editing = false;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    _factorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(watchProjectsProvider);
    return projectsAsync.when(
      data: (projects) {
        final project = projects.cast<Project?>().firstWhere(
          (candidate) => candidate?.projectKey == widget.projectKey,
          orElse: () => null,
        );
        if (project == null) return const SizedBox.shrink();
        final rate = project.purlinInstallRate ?? 10;
        final factor = project.purlinFactor ?? 1.10;
        if (!_editing) {
          _controller.text = rate.toStringAsFixed(2);
          _factorController.text = factor.toStringAsFixed(2);
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Purlin Calculation Variables',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Allowance factor and install rate used by purlin calculations.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  enabled: _editing && !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Install rate (AUD / LM)',
                    prefixText: '\$ ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _factorController,
                  enabled: _editing && !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Purlin allowance factor',
                    hintText: '1.10',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      if (_editing)
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => setState(() => _editing = false),
                          child: const Text('Cancel'),
                        ),
                      FilledButton.icon(
                        onPressed: _saving
                            ? null
                            : _editing
                            ? () => _save(project)
                            : () => setState(() => _editing = true),
                        icon: Icon(_editing ? Icons.save_outlined : Icons.edit),
                        label: Text(_editing ? 'Save rate' : 'Edit rate'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Could not load the purlin install rate: $error'),
        ),
      ),
    );
  }

  Future<void> _save(Project project) async {
    final rate = double.tryParse(_controller.text);
    final factor = double.tryParse(_factorController.text);
    if (rate == null || rate < 0 || factor == null || factor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid install rate and positive factor.'),
        ),
      );
      return;
    }
    final user = ref.read(effectiveCurrentUserProvider).valueOrNull;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(projectRepositoryProvider)
          .updateProjectWithVersion(
            before: project,
            after: project.copyWith(
              purlinInstallRate: rate,
              purlinFactor: factor,
            ),
            userUid: user.id,
          );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _editing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Purlin install rate saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save purlin install rate: $error')),
      );
    }
  }
}
