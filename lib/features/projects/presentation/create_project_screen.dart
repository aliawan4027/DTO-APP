import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../../core/providers/projects_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/active_project_workspace_provider.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/activity_log.dart';
import '../../../data/models/project.dart';
import '../providers/create_project_provider.dart';
import '../utils/contacts_validator.dart';
import '../widgets/tenderers_field.dart';
import '../widgets/tenderer_labels_panel.dart';
import '../widgets/address_autocomplete_field.dart';
import '../widgets/contacts_field.dart';
import '../widgets/project_summary_card.dart';

class CreateProjectScreen extends ConsumerStatefulWidget {
  const CreateProjectScreen({super.key});

  @override
  ConsumerState<CreateProjectScreen> createState() =>
      _CreateProjectScreenState();
}

class _CreateProjectScreenState extends ConsumerState<CreateProjectScreen> {
  bool _showLabelsPanel = false;
  final ScrollController _scrollController = ScrollController();

  final List<String> _sourceOptions = [
    'E1',
    'Referral',
    'RFQ',
    'Procure Pro',
    'Aconex',
  ];
  final List<String> _categoryOptions = ['CC2', 'CC3'];
  final List<String> _departmentOptions = [
    'Govt',
    'Education',
    'Health',
    'Commercial',
    'Defense',
    'Hospitality',
    'Residential',
    'Aged Care',
    'Refurb',
    'Civil',
    'Data Center',
    'Entertainment',
    'Fit Out',
    'Industrial (Heavy)',
    'Industrial (Light)',
    'Medical',
    'Pharmaceutical',
    'Recreation',
    'Retail',
    'Tourism',
    'Mixed Use',
    'Others',
  ];
  final List<String> _stateOptions = [
    'NSW',
    'VIC',
    'ACT',
    'WA',
    'QLD',
    'SA',
    'NT',
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _touchField(String field) {
    ref.read(createProjectFormProvider.notifier).touchField(field);
  }

  Future<void> _pickDate({
    required DateTime? current,
    required DateTime? minDate,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final date = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: minDate ?? DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(primary: AppColors.primaryBlue),
        ),
        child: child!,
      ),
    );
    if (date != null) onPicked(date);
  }

  Future<void> _saveProject() async {
    final form = ref.read(createProjectFormProvider);
    final repo = ref.read(projectRepositoryProvider);
    try {
      final year = form.assignedOn!.year.toString().substring(2);
      final existing = await repo.listProjects();
      final inYear = existing
          .where((p) => p.assignedOn.year == form.assignedOn!.year)
          .length;
      final seq = (inYear + 1).toString().padLeft(3, '0');
      final projectId = 'PW$year$seq-A';

      // Generate projectKey (UUID for Firebase)
      final projectKey =
          'proj_${DateTime.now().millisecondsSinceEpoch}_${projectId.replaceAll('-', '_')}';

      final project = Project(
        id: projectId,
        name: form.projectName,
        source: form.source!,
        status: form.status!,
        liveStage: null,
        tenderers: form.tenderers,
        category: form.category!,
        department: form.department!,
        estimator: form.estimator!,
        dueOn: form.dueOn!,
        assignedOn: form.assignedOn!,
        scope: form.scope,
        contacts: ContactsValidator.parseContacts(form.contacts),
        comments: form.comments,
        state: form.state!,
        address: form.address,
        latitude: form.latitude,
        longitude: form.longitude,
        distanceKm: double.parse(form.distance),
        size: null,
        createdAt: DateTime.now(),
        buildingLabels: form.buildingLabels.isNotEmpty
            ? form.buildingLabels
            : ['A', 'B', 'C'],
        projectKey: projectKey, // Set projectKey
      );

      // Save to Firebase first
      final createdProject = await repo.createProject(project);

      // Save the initial A revision before calculator edits begin, so later
      // revisions can restore the original entries and project ID.
      final user = ref.read(effectiveCurrentUserProvider).valueOrNull;
      try {
        final revisionRepo = ref.read(revisionRepositoryProvider);
        final initialRevision = createdProject.revisionLetter;
        final initialSnapshot = await revisionRepo.captureSnapshot(
          projectKey: createdProject.projectKey!,
          projectData: createdProject.toJson(),
        );
        await revisionRepo.createRevision(
          projectKey: createdProject.projectKey!,
          revision: initialRevision,
          displayId: '${createdProject.baseId}-$initialRevision',
          editedBy: user?.id ?? 'unknown',
          editorName: user?.fullName ?? user?.username ?? 'Unknown user',
          localPrice: createdProject.localPrice ?? 0,
          osPrice: createdProject.osPrice ?? 0,
          hrs: createdProject.hrs ?? 0,
          crs: createdProject.crs ?? 0,
          ratePerTon: createdProject.ratePerTon ?? 0,
          zp: createdProject.zp ?? 0,
          hdg: createdProject.hdg ?? 0,
          changes: const {
            'baseline': 'Initial project and calculator snapshot',
          },
          snapshot: initialSnapshot,
        );
        await repo.updateProjectWithVersion(
          before: createdProject,
          after: createdProject.copyWith(
            revision: initialRevision,
            acceptedRevision: initialRevision,
          ),
          userUid: user?.id ?? 'unknown',
        );
        await revisionRepo.setAcceptedRevision(
          createdProject.projectKey!,
          initialRevision,
        );
      } catch (revisionError) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Project saved; revision A will be initialized when opened. ($revisionError)',
              ),
              backgroundColor: AppColors.warning,
            ),
          );
        }
      }
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.projectCreated,
            description:
                'Created project ${createdProject.name} with initial revision ${createdProject.displayId}.',
            projectKey: createdProject.projectKey,
            projectName: createdProject.name,
          );

      // Wait a moment to ensure Firebase sync
      await Future.delayed(Duration(milliseconds: 500));

      // Invalidate to refresh project list
      ref.invalidate(projectsListProvider);

      // Show success dialog
      if (!mounted) return;
      _showSuccessDialog(projectId, projectKey);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _showConfirmDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Project Creation'),
        content: const Text(
          'Are you sure you want to save this project? '
          'A new project ID will be generated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _saveProject();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(String id, String projectKey) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.success, size: 28),
            const SizedBox(width: 12),
            const Text(
              'Project Created!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Your project has been created successfully.'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Text(
                    'Project ID: ',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    id,
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(createProjectFormProvider.notifier).reset();
            },
            child: const Text('Create another'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              ref.read(createProjectFormProvider.notifier).reset();
              // Force refresh project list
              ref.invalidate(projectsListProvider);
              // Wait for refresh
              await Future.delayed(Duration(milliseconds: 800));
              if (!context.mounted) return;
              final user = ref.read(effectiveCurrentUserProvider).valueOrNull;
              if (user != null && !user.isAdmin) {
                try {
                  final opened = await ref
                      .read(activeProjectWorkspaceProvider(user.id).notifier)
                      .open(projectKey);
                  if (!opened || !mounted) return;
                } catch (_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Project created, but the workspace could not be opened. Please retry from Project Details.',
                        ),
                      ),
                    );
                  }
                  return;
                }
              }
              if (!mounted) return;
              context.go('/steel?projectKey=$projectKey');
            },
            icon: Icon(Icons.calculate, size: 18),
            label: const Text('Calculate Tonnage'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              side: BorderSide(color: AppColors.primaryBlue, width: 2),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(createProjectFormProvider.notifier).reset();
              context.go('/dashboard');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Go to Dashboard'),
          ),
        ],
      ),
    );
  }

  // ─── build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(createProjectFormProvider);
    final notifier = ref.read(createProjectFormProvider.notifier);
    final sw = MediaQuery.of(context).size.width;
    final showSummary = sw >= Responsive.regularMax;
    final summaryW = Responsive.summaryPanelWidth(sw);
    final userRepo = ref.watch(userRepositoryProvider);

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/create-project',
      disableScroll: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SizedBox(
            height: constraints.maxHeight,
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── form (scrollable) ──────────────────────────────────────
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // heading
                              Text(
                                'Create New Project',
                                style: TextStyle(
                                  fontSize: 28 * Responsive.headingScale(sw),
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Fill in all required fields to create a new project',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              SizedBox(height: Responsive.cardGap(sw)),

                              // ── PROJECT DETAILS ──────────────────────────────
                              _section(
                                'PROJECT DETAILS',
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _textField(
                                      label: 'Project Name',
                                      value: form.projectName,
                                      onChanged: notifier.updateProjectName,
                                      onTouched: () =>
                                          _touchField('projectName'),
                                      error:
                                          form.touchedFields.contains(
                                            'projectName',
                                          ) &&
                                          form.projectName.isEmpty,
                                    ),
                                    const SizedBox(height: 20),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _dropdown(
                                            label: 'Source',
                                            value: form.source,
                                            items: _sourceOptions,
                                            onChanged: notifier.updateSource,
                                            onTouched: () =>
                                                _touchField('source'),
                                            error:
                                                form.touchedFields.contains(
                                                  'source',
                                                ) &&
                                                form.source == null,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _dropdown(
                                            label: 'Project Status',
                                            value: form.status?.displayName,
                                            items: const ['Open', 'Live'],
                                            onChanged: (v) =>
                                                notifier.updateStatus(
                                                  v == 'Open'
                                                      ? ProjectStatus.open
                                                      : ProjectStatus.live,
                                                ),
                                            onTouched: () =>
                                                _touchField('status'),
                                            error:
                                                form.touchedFields.contains(
                                                  'status',
                                                ) &&
                                                form.status == null,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    _label('Tenderers', required: true),
                                    const SizedBox(height: 8),
                                    TenderersField(
                                      selectedTenderers: form.tenderers,
                                      onChanged: notifier.updateTenderers,
                                      onEditLabels: () => setState(
                                        () => _showLabelsPanel = true,
                                      ),
                                      showError:
                                          form.touchedFields.contains(
                                            'tenderers',
                                          ) &&
                                          form.tenderers.isEmpty,
                                    ),
                                    const SizedBox(height: 20),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _dropdown(
                                            label: 'Cat',
                                            value: form.category,
                                            items: _categoryOptions,
                                            onChanged: notifier.updateCategory,
                                            onTouched: () =>
                                                _touchField('category'),
                                            error:
                                                form.touchedFields.contains(
                                                  'category',
                                                ) &&
                                                form.category == null,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _dropdown(
                                            label: 'Dept',
                                            value: form.department,
                                            items: _departmentOptions,
                                            onChanged:
                                                notifier.updateDepartment,
                                            onTouched: () =>
                                                _touchField('department'),
                                            error:
                                                form.touchedFields.contains(
                                                  'department',
                                                ) &&
                                                form.department == null,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: Responsive.cardGap(sw)),

                              // ── TEAM ─────────────────────────────────────────
                              _section(
                                'TEAM',
                                FutureBuilder<List<AppUser>>(
                                  future: userRepo.listUsers(),
                                  builder: (ctx, snap) {
                                    if (!snap.hasData) {
                                      return const Center(
                                        child: CircularProgressIndicator(),
                                      );
                                    }
                                    final users = snap.data!
                                        .where(
                                          (u) =>
                                              u.isActive &&
                                              !u.isAdmin &&
                                              u.fullName != null &&
                                              u.fullName!.isNotEmpty,
                                        )
                                        .map((u) => u.fullName!)
                                        .toList();
                                    return _dropdown(
                                      label: 'Estimator Name',
                                      value: form.estimator,
                                      items: users,
                                      onChanged: notifier.updateEstimator,
                                      onTouched: () => _touchField('estimator'),
                                      error:
                                          form.touchedFields.contains(
                                            'estimator',
                                          ) &&
                                          form.estimator == null,
                                    );
                                  },
                                ),
                              ),
                              SizedBox(height: Responsive.cardGap(sw)),

                              // ── DATES ─────────────────────────────────────────
                              _section(
                                'DATES',
                                Row(
                                  children: [
                                    Expanded(
                                      child: _datePicker(
                                        label: 'Due On',
                                        value: form.dueOn,
                                        onTouched: () => _touchField('dueOn'),
                                        onPick: () => _pickDate(
                                          current: form.dueOn,
                                          minDate: form.assignedOn,
                                          onPicked: notifier.updateDueOn,
                                        ),
                                        error:
                                            form.touchedFields.contains(
                                              'dueOn',
                                            ) &&
                                            form.dueOn == null,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _datePicker(
                                        label: 'Assigned On',
                                        value: form.assignedOn,
                                        onTouched: () =>
                                            _touchField('assignedOn'),
                                        onPick: () => _pickDate(
                                          current: form.assignedOn,
                                          minDate: null,
                                          onPicked: (d) {
                                            notifier.updateAssignedOn(d);
                                            if (form.dueOn != null &&
                                                form.dueOn!.isBefore(d)) {
                                              notifier.updateDueOn(d);
                                            }
                                          },
                                        ),
                                        error:
                                            form.touchedFields.contains(
                                              'assignedOn',
                                            ) &&
                                            form.assignedOn == null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: Responsive.cardGap(sw)),

                              // ── SCOPE ─────────────────────────────────────────
                              _section(
                                'SCOPE',
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('SOW', required: false),
                                    const SizedBox(height: 8),
                                    _buildBuildingLabelsField(form, notifier),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Default: A, B, C. Add or remove labels as needed. These will be used in Steel Tonnage Calculator.',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    _label('Contacts', required: true),
                                    const SizedBox(height: 8),
                                    ContactsField(
                                      value: form.contacts,
                                      onChanged: notifier.updateContacts,
                                      onTouched: () => _touchField('contacts'),
                                      showError:
                                          form.touchedFields.contains(
                                            'contacts',
                                          ) &&
                                          (form.contacts.isEmpty ||
                                              ContactsValidator.validate(
                                                    form.contacts,
                                                  ) !=
                                                  null),
                                    ),
                                    const SizedBox(height: 20),
                                    _textField(
                                      label: 'Comments',
                                      value: form.comments,
                                      onChanged: notifier.updateComments,
                                      onTouched: () => _touchField('comments'),
                                      error:
                                          form.touchedFields.contains(
                                            'comments',
                                          ) &&
                                          form.comments.isEmpty,
                                      maxLines: 3,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: Responsive.cardGap(sw)),

                              // ── LOCATION ──────────────────────────────────────
                              _section(
                                'LOCATION',
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 2,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              _label('Address', required: true),
                                              const SizedBox(height: 8),
                                              AddressAutocompleteField(
                                                value: form.address,
                                                onChanged: (v) {
                                                  notifier.updateAddress(v);
                                                  _touchField('address');
                                                },
                                                onSelected: (s) {
                                                  notifier.updateAddress(
                                                    s.displayName,
                                                    lat: s.latitude,
                                                    lng: s.longitude,
                                                  );
                                                  notifier.updateState(s.state);
                                                },
                                                showError:
                                                    form.touchedFields.contains(
                                                      'address',
                                                    ) &&
                                                    (form.address.isEmpty ||
                                                        form.latitude == null),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _dropdown(
                                            label: 'State',
                                            value: form.state,
                                            items: _stateOptions,
                                            onChanged: notifier.updateState,
                                            onTouched: () =>
                                                _touchField('state'),
                                            error:
                                                form.touchedFields.contains(
                                                  'state',
                                                ) &&
                                                form.state == null,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    _textField(
                                      label: 'Distance (km)',
                                      value: form.distance,
                                      onChanged: notifier.updateDistance,
                                      onTouched: () => _touchField('distance'),
                                      error:
                                          form.touchedFields.contains(
                                            'distance',
                                          ) &&
                                          (form.distance.isEmpty ||
                                              double.tryParse(form.distance) ==
                                                  null ||
                                              double.parse(form.distance) <= 0),
                                      keyboardType: TextInputType.number,
                                      hint: 'Enter distance in km (> 0)',
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: Responsive.cardGap(sw)),

                              // On narrow screens (no summary panel), show button in form
                              if (!showSummary)
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: form.isValid
                                        ? _showConfirmDialog
                                        : () => _showMissingPanel(
                                            form.missingFields,
                                          ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: form.isValid
                                          ? AppColors.primaryBlue
                                          : AppColors.inputBorder,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Text(
                                      form.isValid
                                          ? 'Sure to Proceed'
                                          : 'Complete all fields '
                                                '(${form.completedCount}/${form.totalCount})',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ── summary (static) ───────────────────────────────────────
                    if (showSummary)
                      SizedBox(
                        width: summaryW,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(
                            right: 24,
                            top: 24,
                            bottom: 24,
                          ),
                          child: ProjectSummaryCard(
                            formState: form,
                            onProceed: _showConfirmDialog,
                          ),
                        ),
                      ),
                  ],
                ),

                // ── labels panel ──────────────────────────────────────────────
                if (_showLabelsPanel)
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: TendererLabelsPanel(
                      onClose: () => setState(() => _showLabelsPanel = false),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─── helpers ─────────────────────────────────────────────────────────────

  void _showMissingPanel(List<String> fields) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: AppColors.warning,
              size: 26,
            ),
            const SizedBox(width: 10),
            const Text(
              'Missing Fields',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: SizedBox(
          width: 320,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: fields
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Icon(Icons.circle, size: 6, color: AppColors.danger),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              f,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 0),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.border),
    ),
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 20),
        child,
      ],
    ),
  );

  Widget _label(String text, {bool required = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      if (required)
        const Text(
          ' *',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.danger,
          ),
        ),
    ],
  );

  Widget _textField({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
    required VoidCallback onTouched,
    required bool error,
    bool required = true,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: required),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: value,
          maxLines: maxLines,
          keyboardType: keyboardType,
          onTap: onTouched,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: error ? AppColors.danger : AppColors.inputBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: error ? AppColors.danger : AppColors.inputBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: error ? AppColors.danger : AppColors.focusBorder,
                width: 2,
              ),
            ),
          ),
          // Text color adapts to theme
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        if (error)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Required',
              style: TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ),
      ],
    );
  }

  Widget _dropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required VoidCallback onTouched,
    required bool error,
    bool required = true,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: required),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          onChanged: (v) {
            onTouched();
            onChanged(v);
          },
          decoration: InputDecoration(
            hintText: hint ?? 'Select...',
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: error ? AppColors.danger : AppColors.inputBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: error ? AppColors.danger : AppColors.inputBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: error ? AppColors.danger : AppColors.focusBorder,
                width: 2,
              ),
            ),
          ),
          // Text color adapts to theme
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          // Dropdown items with proper constraints
          isExpanded: true,
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
        ),
        if (error)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Required',
              style: TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ),
      ],
    );
  }

  Widget _datePicker({
    required String label,
    required DateTime? value,
    required VoidCallback onTouched,
    required VoidCallback onPick,
    required bool error,
    bool required = true,
  }) {
    final formatted = value != null
        ? DateFormat('dd/MM/yyyy').format(value)
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: required),
        const SizedBox(height: 8),
        InkWell(
          onTap: () {
            onTouched();
            onPick();
          },
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(
                color: error ? AppColors.danger : AppColors.inputBorder,
              ),
              borderRadius: BorderRadius.circular(8),
              color: AppColors.inputBackground,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    formatted.isEmpty ? 'Select date' : formatted,
                    style: TextStyle(
                      fontSize: 14,
                      color: formatted.isEmpty
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  Icons.calendar_today,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (error)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Required',
              style: TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ),
      ],
    );
  }

  Widget _buildBuildingLabelsField(
    CreateProjectFormState form,
    CreateProjectFormNotifier notifier,
  ) {
    final TextEditingController controller = TextEditingController();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Input field to add new label
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText:
                      'Add building label (e.g., A, B, C, Ground Floor, etc.)',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.inputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: AppColors.primaryBlue,
                      width: 2,
                    ),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  filled: true,
                  fillColor: AppColors.inputBackground,
                ),
                style: TextStyle(fontSize: 14),
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty &&
                      !form.buildingLabels.contains(value.trim())) {
                    notifier.updateBuildingLabels([
                      ...form.buildingLabels,
                      value.trim(),
                    ]);
                    controller.clear();
                  }
                },
              ),
            ),
            SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isNotEmpty && !form.buildingLabels.contains(value)) {
                  notifier.updateBuildingLabels([
                    ...form.buildingLabels,
                    value,
                  ]);
                  controller.clear();
                }
              },
              icon: Icon(Icons.add, size: 18),
              label: Text('Add'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        // Display existing labels as chips
        if (form.buildingLabels.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: form.buildingLabels.map((label) {
              return Chip(
                label: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
                backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.1),
                deleteIcon: Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.primaryBlue,
                ),
                onDeleted: () {
                  final updated = form.buildingLabels
                      .where((l) => l != label)
                      .toList();
                  // Keep at least one label
                  if (updated.isNotEmpty) {
                    notifier.updateBuildingLabels(updated);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'At least one building label is required',
                        ),
                        backgroundColor: AppColors.warning,
                      ),
                    );
                  }
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: AppColors.primaryBlue),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}
