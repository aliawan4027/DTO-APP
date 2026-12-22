import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/users_provider.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../core/providers/projects_provider.dart';
import '../../../core/providers/project_provider.dart';
import '../../../core/providers/project_summary_provider.dart';
import '../../../core/providers/cost_matrix_provider.dart';
import '../../../data/models/project.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/activity_log.dart';
import '../../../data/services/address_search_service.dart';
import '../utils/pw_status_options.dart';
import '../utils/status_tint.dart';
import '../utils/formatting_utils.dart';
import '../providers/project_details_providers.dart'
    hide projectsStreamProvider;

/// Inline edit panel. Commercial fields are READ-ONLY (locked).
/// Estimator, 1st Reviewer, 2nd Reviewer are user dropdowns from admin-created users.
/// Address uses existing AddressSearchService for autocomplete.
class ProjectEditPanel extends ConsumerStatefulWidget {
  final Project project;
  final VoidCallback onCancel;
  final void Function(Project updated) onSaved;

  const ProjectEditPanel({
    super.key,
    required this.project,
    required this.onCancel,
    required this.onSaved,
  });

  @override
  ConsumerState<ProjectEditPanel> createState() => _ProjectEditPanelState();
}

class _ProjectEditPanelState extends ConsumerState<ProjectEditPanel> {
  late Project _draft;
  bool _saving = false;
  bool get _isDirty => _draft != widget.project;

  // Address autocomplete state
  final _addressController = TextEditingController();
  List<AddressSuggestion> _addressSuggestions = [];
  bool _addressLoading = false;
  OverlayEntry? _addressOverlay;
  final _addressFocus = FocusNode();
  final _addressLayerLink = LayerLink();

  @override
  void initState() {
    super.initState();
    _draft = widget.project;
    _addressController.text = widget.project.address;
    _addressFocus.addListener(_onAddressFocusChange);
  }

  @override
  void dispose() {
    _removeAddressOverlay();
    _addressController.dispose();
    _addressFocus.removeListener(_onAddressFocusChange);
    _addressFocus.dispose();
    super.dispose();
  }

  void _set(Project Function(Project) fn) =>
      setState(() => _draft = fn(_draft));

  // ── Address autocomplete ──────────────────────────────────────────────────

  void _onAddressFocusChange() {
    if (!_addressFocus.hasFocus) {
      Future.delayed(const Duration(milliseconds: 150), _removeAddressOverlay);
    }
  }

  Future<void> _onAddressChanged(String text) async {
    _set((d) => d.copyWith(address: text));
    if (text.trim().length < 3) {
      _addressSuggestions = [];
      _removeAddressOverlay();
      return;
    }
    setState(() => _addressLoading = true);
    try {
      final service = ref.read(addressSearchServiceProvider);
      final results = await service.search(text);
      if (!mounted) return;
      setState(() {
        _addressSuggestions = results;
        _addressLoading = false;
      });
      if (results.isNotEmpty) {
        _showAddressOverlay();
      } else {
        _removeAddressOverlay();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _addressLoading = false);
      }
    }
  }

  void _selectAddress(AddressSuggestion s) {
    final full = '${s.street}, ${s.suburb} ${s.state} ${s.postcode}'.trim();
    _addressController.text = full;
    _set(
      (d) => d.copyWith(
        address: full,
        state: s.state.isNotEmpty ? s.state : d.state,
        latitude: s.latitude,
        longitude: s.longitude,
      ),
    );
    _removeAddressOverlay();
    _addressFocus.unfocus();
  }

  void _showAddressOverlay() {
    _removeAddressOverlay();
    final overlay = Overlay.of(context);
    _addressOverlay = OverlayEntry(
      builder: (_) {
        final rb = context.findRenderObject() as RenderBox?;
        final w = rb?.size.width ?? 300;
        return Positioned(
          width: w,
          child: CompositedTransformFollower(
            link: _addressLayerLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 44),
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: _addressSuggestions.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (_, i) {
                    final s = _addressSuggestions[i];
                    return InkWell(
                      onTap: () => _selectAddress(s),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.street.isNotEmpty ? s.street : s.displayName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (s.suburb.isNotEmpty)
                              Text(
                                '${s.suburb}, ${s.state} ${s.postcode}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_addressOverlay!);
  }

  void _removeAddressOverlay() {
    _addressOverlay?.remove();
    _addressOverlay = null;
  }

  // ── Save logic ────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (_draft.status == ProjectStatus.live && _draft.liveStage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a Live Stage before saving.')),
      );
      return;
    }
    if (_draft.status == ProjectStatus.rfq &&
        (_draft.rfqCategory == null || _draft.rfqCategory!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose an RFQ Category before saving.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(projectRepositoryProvider);
      final user = ref.read(currentUserProvider).value;
      final activityLog = ref.read(activityLogControllerProvider.notifier);

      // Determine what changed
      final changes = <String, dynamic>{};
      if (widget.project.name != _draft.name) {
        changes['name'] = {'before': widget.project.name, 'after': _draft.name};
      }
      if (widget.project.status != _draft.status) {
        changes['status'] = {
          'before': widget.project.status.displayName,
          'after': _draft.status.displayName,
        };
      }
      if (widget.project.pwStatus != _draft.pwStatus) {
        changes['pwStatus'] = {
          'before': widget.project.pwStatus ?? 'None',
          'after': _draft.pwStatus ?? 'None',
        };
      }
      if (widget.project.scope != _draft.scope) {
        changes['scope'] = {
          'before': widget.project.scope,
          'after': _draft.scope,
        };
      }
      if (widget.project.comments != _draft.comments) {
        changes['comments'] = {
          'before': widget.project.comments,
          'after': _draft.comments,
        };
      }
      if (widget.project.address != _draft.address) {
        changes['address'] = {
          'before': widget.project.address,
          'after': _draft.address,
        };
      }
      if (widget.project.estimator != _draft.estimator) {
        changes['estimator'] = {
          'before': widget.project.estimator,
          'after': _draft.estimator,
        };
      }
      if (widget.project.reviewer1 != _draft.reviewer1) {
        changes['reviewer1'] = {
          'before': widget.project.reviewer1,
          'after': _draft.reviewer1,
        };
      }
      if (widget.project.reviewer2 != _draft.reviewer2) {
        changes['reviewer2'] = {
          'before': widget.project.reviewer2,
          'after': _draft.reviewer2,
        };
      }

      final saved = await repo.updateProjectWithVersion(
        before: widget.project,
        after: _draft.copyWith(
          updatedAt: DateTime.now(),
          updatedBy: user?.id ?? 'unknown',
        ),
        userUid: user?.id ?? 'unknown',
      );

      // Log the activity
      await activityLog.logAction(
        action: widget.project.status != saved.status
            ? ActivityAction.projectStatusChanged
            : ActivityAction.projectEdited,
        description: widget.project.status != saved.status
            ? 'Changed project status from ${widget.project.status.displayName} to ${saved.status.displayName}'
            : 'Updated project: ${_draft.name}',
        projectKey: _draft.projectKey,
        projectName: _draft.name,
        changes: changes.isNotEmpty ? changes : null,
        status: 'Success',
      );

      // Invalidate providers to force refresh
      ref.invalidate(projectsStreamProvider);
      ref.invalidate(watchProjectsProvider);
      ref.invalidate(projectsListProvider);
      ref.invalidate(filteredProjectsProvider);
      ref.invalidate(projectListFiltersProvider);
      final savedProjectKey = saved.projectKey;
      if (savedProjectKey != null) {
        ref.invalidate(projectActivityProvider(savedProjectKey));
      }

      widget.onSaved(saved);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save project changes: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _confirmCancel() async {
    if (!_isDirty) {
      widget.onCancel();
      return;
    }
    final discard =
        await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Discard unsaved changes?'),
            content: const Text('All edits will be lost.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep editing'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text('Discard'),
              ),
            ],
          ),
        ) ??
        false;
    if (discard) widget.onCancel();
  }

  // ── Keyboard shortcut ─────────────────────────────────────────────────────

  void _handleKey(KeyEvent e) {
    if (e is KeyDownEvent &&
        HardwareKeyboard.instance.isControlPressed &&
        e.logicalKey == LogicalKeyboardKey.keyS) {
      if (_isDirty && !_saving) {
        _save();
      }
    }
    if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
      _confirmCancel();
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final tint = StatusTint.of(_draft.status);
    final usersAsync = ref.watch(usersListProvider);
    final activeUsers =
        usersAsync.value?.where((u) => u.isActive).toList() ?? [];
    final projectKey = _draft.projectKey;
    final summary = projectKey == null
        ? null
        : ref
              .watch(
                projectSummaryProvider(
                  ProjectSummaryParams(projectKey: projectKey),
                ),
              )
              .valueOrNull;
    final band = ref
        .watch(costMatrixProvider)
        .valueOrNull
        ?.bandFor(summary?.steelMass ?? 0);
    final ratePerTon = summary != null && summary.steelMass > 0
        ? summary.steelTotal / summary.steelMass
        : _draft.ratePerTon;

    return KeyboardListener(
      focusNode: FocusNode(),
      onKeyEvent: _handleKey,
      child: Container(
        decoration: BoxDecoration(
          color: tint.cardBg,
          border: Border(top: BorderSide(color: tint.borderColor, width: 1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Toolbar ──────────────────────────────────────────
            _Toolbar(
              isDirty: _isDirty,
              saving: _saving,
              onCancel: _confirmCancel,
              onSave: _save,
            ),

            // ── Sections ─────────────────────────────────────────
            Padding(
              padding: EdgeInsets.all(sw < 1366 ? 16 : 20),
              child: Wrap(
                spacing: 20,
                runSpacing: 20,
                children: [
                  _buildProjectSection(tint),
                  _buildTeamSection(tint, activeUsers),
                  _buildCommercialSection(
                    tint,
                    localPrice:
                        band?.localPrice('hrsRate') ?? _draft.localPrice,
                    osPrice: band?.offshorePrice('hrsRate') ?? _draft.osPrice,
                    hrs: band?.netRate('hrsRate') ?? _draft.hrs,
                    ratePerTon: ratePerTon,
                  ), // READ-ONLY, populated from the calculators
                  _buildDatesSection(tint),
                  _buildScopeSection(tint),
                  _buildLocationSection(tint),
                  _buildRfiSection(tint),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section containers ────────────────────────────────────────────────────

  Widget _sectionBox(
    String title,
    StatusTint tint,
    List<Widget> children, {
    bool locked = false,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: locked ? 0.5 : 0.80),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tint.borderColor, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: locked ? AppColors.textMuted : tint.leftBarColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: locked ? AppColors.textMuted : AppColors.textPrimary,
                    letterSpacing: 0.8,
                  ),
                ),
                if (locked) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.lock_outline,
                    size: 12,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Read-only',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  // ── PROJECT section ───────────────────────────────────────────────────────

  Widget _buildProjectSection(StatusTint tint) {
    return _sectionBox('PROJECT', tint, [
      _lockedField('Project ID', _draft.displayId, icon: Icons.lock_outline),
      _dropdown<ProjectStatus>(
        label: 'Project Status',
        value: _draft.status,
        items: ProjectStatus.values,
        itemLabel: (s) => s.displayName,
        onChanged: (v) {
          if (v == null) return;
          _set(
            (d) => d.copyWith(
              status: v,
              clearLiveStage: v != ProjectStatus.live,
              clearRfqCategory: v != ProjectStatus.rfq,
            ),
          );
        },
      ),
      if (_draft.status == ProjectStatus.live)
        _dropdown<LiveStage?>(
          label: 'Live Stage *',
          value: _draft.liveStage,
          items: [null, ...LiveStage.values],
          itemLabel: (s) => s?.displayName ?? '— Select —',
          onChanged: (v) => _set((d) => d.copyWith(liveStage: v)),
        ),
      if (_draft.status == ProjectStatus.rfq)
        _dropdown<String?>(
          label: 'RFQ Category *',
          value: _draft.rfqCategory,
          items: [null, 'Open', 'Live'],
          itemLabel: (s) => s ?? '— Select —',
          onChanged: (v) => _set((d) => d.copyWith(rfqCategory: v)),
        ),
      _dropdown<ProjectSize?>(
        label: 'Project Size',
        value: _draft.size,
        items: [null, ...ProjectSize.values],
        itemLabel: (s) => s?.displayName ?? '— No size —',
        onChanged: (v) => _set((d) => d.copyWith(size: v)),
      ),
      _dropdown<String?>(
        label: 'PW Status',
        value: _draft.pwStatus,
        items: [null, ...kPwStatusOptions],
        itemLabel: (s) => s ?? '— Select —',
        onChanged: (v) => _set((d) => d.copyWith(pwStatus: v)),
      ),
      _textField(
        label: 'Project Name',
        value: _draft.name,
        onChanged: (v) => _set((d) => d.copyWith(name: v)),
      ),
      _dropdown<String>(
        label: 'Source',
        value: _draft.source,
        items: kSourceOptions,
        itemLabel: (s) => s,
        onChanged: (v) {
          if (v != null) _set((d) => d.copyWith(source: v));
        },
      ),
      _dropdown<String>(
        label: 'Category',
        value: _draft.category,
        items: kCategoryOptions,
        itemLabel: (s) => s,
        onChanged: (v) {
          if (v != null) _set((d) => d.copyWith(category: v));
        },
      ),
      _dropdown<String>(
        label: 'Department',
        value: _draft.department,
        items: kDepartmentOptions,
        itemLabel: (s) => s,
        onChanged: (v) {
          if (v != null) _set((d) => d.copyWith(department: v));
        },
      ),
    ]);
  }

  // ── TEAM section (user dropdowns) ─────────────────────────────────────────

  Widget _buildTeamSection(StatusTint tint, List<AppUser> users) {
    final names = users.map((u) => u.fullName ?? u.username).toList();
    final nullableNames = <String?>[null, ...names];

    return _sectionBox('TEAM', tint, [
      _userDropdown(
        label: 'Estimator',
        value: _draft.estimator.isNotEmpty ? _draft.estimator : null,
        users: nullableNames,
        onChanged: (v) => _set((d) => d.copyWith(estimator: v ?? '')),
      ),
      _userDropdown(
        label: '1st Reviewer',
        value: _draft.reviewer1,
        users: nullableNames,
        onChanged: (v) => _set((d) => d.copyWith(reviewer1: v)),
        excludeValue: _draft.reviewer2,
      ),
      _userDropdown(
        label: '2nd Reviewer',
        value: _draft.reviewer2,
        users: nullableNames,
        onChanged: (v) => _set((d) => d.copyWith(reviewer2: v)),
        excludeValue: _draft.reviewer1,
      ),
    ]);
  }

  // ── COMMERCIAL section — READ-ONLY ────────────────────────────────────────

  Widget _buildCommercialSection(
    StatusTint tint, {
    required double? localPrice,
    required double? osPrice,
    required double? hrs,
    required double? ratePerTon,
  }) {
    return _sectionBox('COMMERCIAL', tint, [
      _lockedField('Local Price', formatCurrency(localPrice)),
      _lockedField('OS Price', formatCurrency(osPrice)),
      _lockedField('HRS', formatCurrency(hrs)),
      _lockedField('CRS', '-'),
      _lockedField('Rate Per Ton', formatCurrency(ratePerTon)),
    ], locked: true);
  }

  // ── DATES section ─────────────────────────────────────────────────────────

  Widget _buildDatesSection(StatusTint tint) {
    return _sectionBox('DATES', tint, [
      _datePicker(
        label: 'Assigned On',
        value: _draft.assignedOn,
        onPicked: (d) => _set((p) => p.copyWith(assignedOn: d)),
      ),
      _datePicker(
        label: 'Due On',
        value: _draft.dueOn,
        onPicked: (d) => _set((p) => p.copyWith(dueOn: d)),
      ),
      _datePicker(
        label: 'Submitted On',
        value: _draft.submittedOn,
        onPicked: (d) => _set((p) => p.copyWith(submittedOn: d)),
      ),
      _datePicker(
        label: 'Completed On',
        value: _draft.completedOn,
        onPicked: (d) => _set((p) => p.copyWith(completedOn: d)),
      ),
      _datePicker(
        label: 'Award Date',
        value: _draft.awardDate,
        onPicked: (d) => _set((p) => p.copyWith(awardDate: d)),
      ),
    ]);
  }

  // ── SCOPE section ─────────────────────────────────────────────────────────

  Widget _buildScopeSection(StatusTint tint) {
    return _sectionBox('SCOPE', tint, [
      _textField(
        label: 'Scope of Work',
        value: _draft.scope,
        maxLines: 3,
        onChanged: (v) => _set((d) => d.copyWith(scope: v)),
      ),
      _textField(
        label: 'Based On',
        value: _draft.basedOn ?? '',
        onChanged: (v) =>
            _set((d) => d.copyWith(basedOn: v.isEmpty ? null : v)),
      ),
      _textField(
        label: 'Comments',
        value: _draft.comments,
        maxLines: 2,
        onChanged: (v) => _set((d) => d.copyWith(comments: v)),
      ),
    ]);
  }

  // ── LOCATION section with address autocomplete ────────────────────────────

  Widget _buildLocationSection(StatusTint tint) {
    return _sectionBox('LOCATION', tint, [
      _dropdown<String>(
        label: 'State',
        value: _draft.state.isNotEmpty ? _draft.state : kStateOptions.first,
        items: kStateOptions,
        itemLabel: (s) => s,
        onChanged: (v) {
          if (v != null) _set((d) => d.copyWith(state: v));
        },
      ),
      _addressField(),
      _numField(
        label: 'Distance (km)',
        value: _draft.distanceKm,
        onChanged: (v) => _set((d) => d.copyWith(distanceKm: v ?? 0)),
      ),
    ]);
  }

  Widget _addressField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Address',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          CompositedTransformTarget(
            link: _addressLayerLink,
            child: TextField(
              controller: _addressController,
              focusNode: _addressFocus,
              onChanged: _onAddressChanged,
              style: const TextStyle(fontSize: 13),
              decoration: _inputDec().copyWith(
                hintText: 'Start typing address…',
                suffixIcon: _addressLoading
                    ? Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── RFI section ───────────────────────────────────────────────────────────

  Widget _buildRfiSection(StatusTint tint) {
    final rfi = _draft.rfi ?? RfiData.empty();
    return _sectionBox('RFI', tint, [
      _rfiRow(
        'RFI Received',
        rfi.rfiReceived,
        (m) => _set((d) => d.copyWith(rfi: rfi.copyWith(rfiReceived: m))),
      ),
      _rfiRow(
        'RFI In Process',
        rfi.rfiInProcess,
        (m) => _set((d) => d.copyWith(rfi: rfi.copyWith(rfiInProcess: m))),
      ),
      _rfiRow(
        'Stage 1 Rev',
        rfi.stage1Rev,
        (m) => _set((d) => d.copyWith(rfi: rfi.copyWith(stage1Rev: m))),
      ),
      _rfiRow(
        'Stage 2 Rev',
        rfi.stage2Rev,
        (m) => _set((d) => d.copyWith(rfi: rfi.copyWith(stage2Rev: m))),
      ),
      _rfiRow(
        'Rev by Unit 3',
        rfi.revByUnit3,
        (m) => _set((d) => d.copyWith(rfi: rfi.copyWith(revByUnit3: m))),
      ),
      _rfiRow(
        'JK to Dispatch',
        rfi.jkToDispatch,
        (m) => _set((d) => d.copyWith(rfi: rfi.copyWith(jkToDispatch: m))),
      ),
    ]);
  }

  // ── Field helpers ─────────────────────────────────────────────────────────

  Widget _lockedField(String label, String value, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 4),
                Icon(icon, size: 10, color: AppColors.textMuted),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.tableHeader,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _textField({
    required String label,
    required String value,
    int maxLines = 1,
    required ValueChanged<String> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            initialValue: value,
            maxLines: maxLines,
            onChanged: onChanged,
            style: const TextStyle(fontSize: 13),
            decoration: _inputDec(),
          ),
        ],
      ),
    );
  }

  Widget _numField({
    required String label,
    required double? value,
    required ValueChanged<double?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            initialValue: value != null && value != 0
                ? value.toStringAsFixed(2)
                : '',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (v) => onChanged(double.tryParse(v)),
            style: const TextStyle(fontSize: 13),
            decoration: _inputDec(),
          ),
        ],
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.inputBorder),
              borderRadius: BorderRadius.circular(8),
              color: AppColors.surface,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                isExpanded: true,
                isDense: true,
                items: items
                    .map(
                      (e) => DropdownMenuItem<T>(
                        value: e,
                        child: Text(
                          itemLabel(e),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dropdown populated from active users
  Widget _userDropdown({
    required String label,
    required String? value,
    required List<String?> users,
    required ValueChanged<String?> onChanged,
    String? excludeValue,
  }) {
    final filtered = users
        .where((u) => excludeValue == null || u != excludeValue)
        .toList();

    // Ensure current value is in list (may have been created before user existed)
    if (value != null && !filtered.contains(value)) {
      filtered.insert(1, value);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.inputBorder),
              borderRadius: BorderRadius.circular(8),
              color: AppColors.surface,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: value,
                isExpanded: true,
                isDense: true,
                hint: const Text(
                  '— Select user —',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
                items: filtered
                    .map(
                      (u) => DropdownMenuItem<String?>(
                        value: u,
                        child: Text(
                          u ?? '— None —',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _datePicker({
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime> onPicked,
  }) {
    final fmt = DateFormat('dd/MM/yyyy');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: value ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
                builder: (ctx, child) => Theme(
                  data: Theme.of(ctx).copyWith(
                    colorScheme: ColorScheme.light(
                      primary: AppColors.primaryBlue,
                    ),
                  ),
                  child: child!,
                ),
              );
              if (picked != null) onPicked(picked);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.inputBorder),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value != null ? fmt.format(value) : 'Select date',
                      style: TextStyle(
                        fontSize: 13,
                        color: value != null
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rfiRow(
    String label,
    RfiMilestone milestone,
    ValueChanged<RfiMilestone> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inputBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<RfiStatus>(
                      value: milestone.status,
                      isDense: true,
                      isExpanded: true,
                      items: RfiStatus.values
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(
                                s.displayName,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) onChanged(milestone.copyWith(status: v));
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: milestone.date ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                          colorScheme: ColorScheme.light(
                            primary: AppColors.primaryBlue,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      onChanged(milestone.copyWith(date: picked));
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.inputBorder),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            milestone.date != null
                                ? DateFormat(
                                    'dd/MM/yyyy',
                                  ).format(milestone.date!)
                                : 'No date',
                            style: TextStyle(
                              fontSize: 12,
                              color: milestone.date != null
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.calendar_today,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDec() => InputDecoration(
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.inputBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.inputBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: AppColors.primaryBlue, width: 1.5),
    ),
    filled: true,
    fillColor: AppColors.surface,
  );
}

// ── Toolbar ───────────────────────────────────────────────────────────────

class _Toolbar extends StatelessWidget {
  final bool isDirty;
  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _Toolbar({
    required this.isDirty,
    required this.saving,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: AppColors.tableHeader,
      child: Row(
        children: [
          if (isDirty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.warning),
              ),
              child: const Text(
                '● Unsaved changes',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.warning,
                ),
              ),
            ),
          const Spacer(),
          Text(
            'Ctrl+S to save  ·  Esc to cancel',
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(width: 16),
          TextButton(
            onPressed: saving ? null : onCancel,
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: (saving || !isDirty) ? null : onSave,
            icon: saving
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save, size: 16),
            label: const Text('Save'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }
}
