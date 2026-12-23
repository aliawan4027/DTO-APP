import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/app_zoom_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/page_heading.dart';
import '../../../core/widgets/shared_sidebar_items.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _saving = false;
  bool _hidePasswords = true;
  double? _previewZoom;

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _changePassword(String userId) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(userRepositoryProvider)
          .changePassword(
            userId: userId,
            currentPassword: _currentPassword.text,
            newPassword: _newPassword.text,
          );
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated successfully.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final settingsMaxWidth = screenWidth >= 1920
        ? 1040.0
        : screenWidth >= 1440
        ? 820.0
        : 560.0;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final userKey = user?.id ?? 'guest';
    final accentScheme = ref.watch(appAccentColorProvider(userKey));
    final zoom = ref.watch(appZoomProvider);
    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/settings',
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeading(
              eyebrow: 'Account',
              title: 'Settings',
              subtitle:
                  'Choose how the application looks and manage your account.',
            ),
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: settingsMaxWidth),
              child: Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.palette_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Appearance',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Choose an application colour scheme.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: AppAccentColorNotifier.schemes.entries
                                .map((entry) {
                                  final selected = entry.key == accentScheme;
                                  return ChoiceChip(
                                    label: Text(
                                      AppAccentColorNotifier.labels[entry.key]!,
                                    ),
                                    avatar: CircleAvatar(
                                      radius: 8,
                                      backgroundColor: entry.value,
                                    ),
                                    selected: selected,
                                    onSelected: (_) => ref
                                        .read(
                                          appAccentColorProvider(
                                            userKey,
                                          ).notifier,
                                        )
                                        .setScheme(entry.key),
                                  );
                                })
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.zoom_in_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Application zoom',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Scale the entire application on this device.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Zoom out',
                                onPressed: zoom <= AppZoomNotifier.minZoom
                                    ? null
                                    : () => ref
                                          .read(appZoomProvider.notifier)
                                          .setZoom(zoom - .05),
                                icon: const Icon(Icons.remove),
                              ),
                              Expanded(
                                child: Slider(
                                  min: AppZoomNotifier.minZoom,
                                  max: AppZoomNotifier.maxZoom,
                                  divisions: 38,
                                  value: _previewZoom ?? zoom,
                                  label:
                                      '${((_previewZoom ?? zoom) * 100).round()}%',
                                  onChanged: (value) =>
                                      setState(() => _previewZoom = value),
                                  onChangeEnd: (value) {
                                    ref
                                        .read(appZoomProvider.notifier)
                                        .setZoom(value);
                                    setState(() => _previewZoom = null);
                                  },
                                ),
                              ),
                              IconButton(
                                tooltip: 'Zoom in',
                                onPressed: zoom >= AppZoomNotifier.maxZoom
                                    ? null
                                    : () => ref
                                          .read(appZoomProvider.notifier)
                                          .setZoom(zoom + .05),
                                icon: const Icon(Icons.add),
                              ),
                              Text(
                                '${((_previewZoom ?? zoom) * 100).round()}%',
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () =>
                                ref.read(appZoomProvider.notifier).setZoom(1),
                            child: const Text('Reset to 100%'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.lock_reset,
                                  color: AppColors.primaryBlue,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Change password',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              user == null
                                  ? 'Signed-in account'
                                  : 'Account: ${user.username}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 20),
                            _passwordField(
                              controller: _currentPassword,
                              label: 'Current password',
                              validator: (value) =>
                                  value == null || value.isEmpty
                                  ? 'Enter your current password'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            _passwordField(
                              controller: _newPassword,
                              label: 'New password',
                              validator: (value) {
                                if (value == null || value.length < 8) {
                                  return 'Use at least 8 characters';
                                }
                                if (!value.contains(RegExp(r'[A-Za-z]')) ||
                                    !value.contains(RegExp(r'[0-9]'))) {
                                  return 'Include at least one letter and one number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _passwordField(
                              controller: _confirmPassword,
                              label: 'Confirm new password',
                              validator: (value) => value != _newPassword.text
                                  ? 'Passwords do not match'
                                  : null,
                            ),
                            const SizedBox(height: 20),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.icon(
                                onPressed: user == null || _saving
                                    ? null
                                    : () => _changePassword(user.id),
                                icon: _saving
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.save_outlined, size: 18),
                                label: Text(
                                  _saving ? 'Saving…' : 'Update password',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
  }) => TextFormField(
    controller: controller,
    obscureText: _hidePasswords,
    validator: validator,
    autofillHints: label == 'Current password'
        ? const [AutofillHints.password]
        : const [AutofillHints.newPassword],
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        tooltip: _hidePasswords ? 'Show password' : 'Hide password',
        onPressed: () => setState(() => _hidePasswords = !_hidePasswords),
        icon: Icon(
          _hidePasswords
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
        ),
      ),
    ),
  );
}
