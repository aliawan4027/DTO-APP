import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/project_provider.dart';
import '../../../core/providers/project_summary_provider.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../data/models/project.dart';
import '../../../domain/steel/tender_summary.dart';
import '../../../domain/steel/project_summary_calculator.dart';
import '../../steel/presentation/widgets/project_selector.dart';
import '../data/project_cost_summary_export.dart';
import 'widgets/summary_table.dart';
import 'widgets/summary_section_card.dart';

class ProjectCostSummaryScreen extends ConsumerStatefulWidget {
  final String? initialProjectKey;
  const ProjectCostSummaryScreen({super.key, this.initialProjectKey});

  @override
  ConsumerState<ProjectCostSummaryScreen> createState() =>
      _ProjectCostSummaryScreenState();
}

class _ProjectCostSummaryScreenState
    extends ConsumerState<ProjectCostSummaryScreen> {
  String? _projectKey;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _projectKey = widget.initialProjectKey;
  }

  String _number(double n) => n
      .toStringAsFixed(2)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  String _money(double n) => '\$${_number(n)}';

  Future<void> _edit(Project project, TenderLine line) async {
    final qty = TextEditingController(text: line.quantity.toString());
    final rate = TextEditingController(text: line.rate.toString());
    final result = await showDialog<(double?, double?)>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${line.code}  ${line.description}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qty,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: 'Quantity (${line.unit})'),
            ),
            TextField(
              controller: rate,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Rate (AUD)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, (null, null)),
            child: const Text('Use calculator value'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final q = double.tryParse(qty.text);
              final r = double.tryParse(rate.text);
              if (q != null &&
                  r != null &&
                  q.isFinite &&
                  r.isFinite &&
                  q >= 0 &&
                  r >= 0) {
                Navigator.pop(dialogContext, (q, r));
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    qty.dispose();
    rate.dispose();
    if (result == null || !mounted) return;
    final values = {...?project.tenderSummaryInputs};
    if (result.$1 == null || result.$2 == null) {
      values.remove('${line.code}.qty');
      values.remove('${line.code}.rate');
    } else {
      values['${line.code}.qty'] = result.$1!;
      values['${line.code}.rate'] = result.$2!;
    }
    await _saveInputs(project, values);
  }

  Future<void> _editOffshoreRate(
    Project project,
    TenderSummary report,
    bool fabrication,
  ) async {
    final key = fabrication
        ? TenderSummary.offshoreFabricationKey
        : TenderSummary.offshoreInstallationKey;
    final current = fabrication
        ? report.offshoreFabricationRate
        : report.offshoreInstallationRate;
    final controller = TextEditingController(text: current?.toString() ?? '');
    String? error;
    final result = await showDialog<({double? rate, bool reset})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            fabrication
                ? 'Offshore steel fabrication & supply'
                : 'Offshore site installation',
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Rate (AUD / ton)',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, (rate: null, reset: true)),
              child: const Text('Use default'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final rate = double.tryParse(
                  controller.text.replaceAll(',', '').trim(),
                );
                if (rate == null || !rate.isFinite || rate < 0) {
                  setDialogState(
                    () => error = 'Enter a valid non-negative rate',
                  );
                  return;
                }
                Navigator.pop(dialogContext, (rate: rate, reset: false));
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    final values = {...?project.tenderSummaryInputs};
    if (result.reset) {
      values.remove(key);
    } else {
      values[key] = result.rate!;
    }
    await _saveInputs(project, values);
  }

  Future<void> _saveInputs(Project project, Map<String, double> values) async {
    final user = ref.read(effectiveCurrentUserProvider).value;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(projectRepositoryProvider)
          .updateProjectWithVersion(
            before: project,
            after: project.copyWith(tenderSummaryInputs: values),
            userUid: user.id,
          );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save summary: $error')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _export(
    Project project,
    TenderSummary report,
    Map<String, List<SummarySourceItem>> sources,
    String format,
  ) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Export project cost summary',
        fileName:
            'cost-summary-${project.id.replaceAll(RegExp(r"[^A-Za-z0-9_-]"), "-")}.$format',
        type: FileType.custom,
        allowedExtensions: [format],
      );
      if (path == null) return;
      final bytes = format == 'xlsx'
          ? ProjectCostSummaryExport.excelBytes(project, report, sources)
          : ProjectCostSummaryExport.pdfText(
              project,
              report,
              sources,
            ).codeUnits;
      await File(path).writeAsBytes(bytes, flush: true);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Summary exported to $path')));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export summary: $error')),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(watchProjectsProvider).valueOrNull;
    final project = projects?.cast<Project?>().firstWhere(
      (p) => p?.projectKey == _projectKey,
      orElse: () => null,
    );
    final summary = _projectKey == null
        ? null
        : ref.watch(
            projectSummaryProvider(
              ProjectSummaryParams(projectKey: _projectKey!),
            ),
          );
    final report = summary?.valueOrNull?.tenderSummary;
    final theme = Theme.of(context);
    final selector = ProjectSelector(
      selectedProjectKey: _projectKey,
      showFieldLabel: false,
      onProjectSelected: (key) => setState(() => _projectKey = key),
    );
    final export = PopupMenuButton<String>(
      enabled: !_saving && project != null && report != null,
      tooltip: 'Export Summary',
      onSelected: (format) =>
          _export(project!, report!, summary!.valueOrNull!.sourceItems, format),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
        PopupMenuItem(value: 'xlsx', child: Text('Export Excel')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.file_download_outlined,
              size: 17,
              color: theme.colorScheme.onPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              'Export Summary',
              style: TextStyle(
                color: theme.colorScheme.onPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              size: 17,
              color: theme.colorScheme.onPrimary,
            ),
          ],
        ),
      ),
    );
    final title = Text(
      'Project Cost Summary',
      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    );
    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/project-cost-summary',
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 2000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 700) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title,
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: selector),
                            const SizedBox(width: 8),
                            export,
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: title),
                      SizedBox(width: 250, child: selector),
                      const SizedBox(width: 10),
                      export,
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              if (_projectKey == null)
                _panel(
                  child: const Text(
                    'Select a project to view its tender summary.',
                  ),
                )
              else if (project == null)
                const Center(child: CircularProgressIndicator())
              else if (summary != null)
                summary.when(
                  skipLoadingOnReload: true,
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) =>
                      _panel(child: Text('Unable to load summary: $error')),
                  data: (value) {
                    final report = value.tenderSummary;
                    if (report == null)
                      return _panel(child: const Text('Summary unavailable.'));
                    final overview = _panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _heading(
                            'Tender summary',
                            Icons.table_chart_outlined,
                          ),
                          const SizedBox(height: 8),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              if (constraints.maxWidth < 1100) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _overviewTable(project, report),
                                    const SizedBox(height: 8),
                                    _allocationTable(report),
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 7,
                                    child: _overviewTable(project, report),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 3,
                                    child: _allocationTable(report),
                                  ),
                                ],
                              );
                            },
                          ),
                          if (report.hasIncompleteOffshoreRates)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Offshore rates are incomplete. Totals include priced sections only. Use the pencil to enter rates.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                        ],
                      ),
                    );
                    Widget sectionCard(TenderSection section) =>
                        SummarySectionCard(
                          key: ValueKey(section.title),
                          initiallyExpanded: false,
                          title: section.title,
                          count: section.lines.length,
                          subtotal: _money(section.total),
                          child: _sectionTable(project, report, section),
                        );
                    const leftTitles = [
                      'Hot Rolled Steel Supply',
                      'Additional Scope Items',
                    ];
                    final leftColumn = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final title in leftTitles)
                          for (final section in report.sections)
                            if (section.title == title) ...[
                              const SizedBox(height: 10),
                              sectionCard(section),
                            ],
                      ],
                    );
                    final sections = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _heading('Tender sections', Icons.view_list_outlined),
                        const SizedBox(height: 8),
                        for (final section in report.sections)
                          if (!leftTitles.contains(section.title)) ...[
                            sectionCard(section),
                            const SizedBox(height: 8),
                          ],
                      ],
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _projectStrip(project, report),
                        const SizedBox(height: 10),
                        overview,
                        const SizedBox(height: 10),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth < 800) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  leftColumn,
                                  const SizedBox(height: 10),
                                  sections,
                                ],
                              );
                            }
                            final available = constraints.maxWidth - 10;
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: available * .5,
                                  child: leftColumn,
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: available * .5,
                                  child: sections,
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(String title, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 17, color: colors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _projectStrip(Project project, TenderSummary report) {
    final colors = Theme.of(context).colorScheme;
    Widget chip(String text, Color color, {bool total = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        gradient: total ? SummaryColors.total : null,
        color: total
            ? null
            : Color.alphaBlend(color.withValues(alpha: .18), colors.surface),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: total ? Colors.white : colors.onSurface,
        ),
      ),
    );
    return _panel(
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '${project.id} · ${project.name}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
          Text(
            'Rev ${project.revisionLetter}',
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
          chip(project.status.displayName, colors.primary),
          chip(
            'Tender total  ${_money(report.total)}',
            Colors.red,
            total: true,
          ),
          chip(
            'Hot rolled  ${_number(report.steelTons)} T',
            SummaryColors.steel,
          ),
          chip(
            'Cold rolled  ${_number(report.purlinTons)} T',
            SummaryColors.purlins,
          ),
        ],
      ),
    );
  }

  Widget _panel({required Widget child}) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }

  Widget _sectionTable(
    Project project,
    TenderSummary report,
    TenderSection section,
  ) => _table(
    [
      for (final line in section.lines)
        DataRow(
          cells: [
            DataCell(Text(line.code)),
            DataCell(Text(line.description)),
            DataCell(Text(_number(line.quantity))),
            DataCell(Text(line.unit)),
            DataCell(
              Text(
                line.code == '2.26'
                    ? '${_number(line.rate * 100)}%'
                    : _money(line.rate),
              ),
            ),
            DataCell(Text(_money(line.cost))),
            DataCell(
              line.editable
                  ? IconButton(
                      tooltip: 'Edit quantity and rate',
                      onPressed: _saving ? null : () => _edit(project, line),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ..._footer(report, section),
    ],
    const ['Code', 'Description', 'Qty', 'Unit', 'Rate', 'Cost', ''],
  );

  Widget _overviewTable(Project project, TenderSummary report) {
    final overview = ProjectCostSummaryExport.overview(report);
    return _table([
      for (final row in overview.rows)
        DataRow(
          color: row.first == 'Total tender sum'
              ? WidgetStatePropertyAll(
                  Theme.of(context).colorScheme.primaryContainer,
                )
              : null,
          cells: [
            for (final (index, value) in row.indexed)
              DataCell(
                index == 5 && row.first == 'Steel Fabrication & Supply'
                    ? SafeTooltip(
                        message: 'Edit offshore rate',
                        child: InkWell(
                          onTap: _saving
                              ? null
                              : () => _editOffshoreRate(
                                  project,
                                  report,
                                  row.first == 'Steel Fabrication & Supply',
                                ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  value == null
                                      ? '—'
                                      : _money((value as num).toDouble()),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(Icons.edit_outlined, size: 13),
                            ],
                          ),
                        ),
                      )
                    : Text(
                        value == null
                            ? '—'
                            : value is num
                            ? index == 1
                                  ? _number(value.toDouble())
                                  : _optionalMoney(value.toDouble())
                            : value.toString(),
                      ),
              ),
          ],
        ),
    ], overview.headers);
  }

  Widget _allocationTable(TenderSummary report) {
    if (report.steelGroupSummaries.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Hot rolled allocation',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            'Assign a Summary group to STEEL rows to show the tonnage split.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Hot rolled allocation',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        _table(
          [
            for (final group in report.steelGroupSummaries)
              DataRow(
                cells: [
                  DataCell(Text(group.label)),
                  DataCell(Text(_number(group.tons))),
                  DataCell(Text(_money(group.cost))),
                ],
              ),
          ],
          const ['Summary group', 'Tons', 'Cost'],
        ),
      ],
    );
  }

  Widget _table(List<DataRow> rows, List<String> headers) => SummaryTable(
    headers: headers,
    rows: rows,
    groupMarkets: headers.isNotEmpty && headers.first == 'Section',
  );

  String _optionalMoney(double? value) => value == null ? '—' : _money(value);

  List<DataRow> _footer(TenderSummary report, TenderSection section) {
    final index = report.sections.indexOf(section);
    DataRow line(String code, String label, double cost, {String rate = ''}) =>
        DataRow(
          cells: [
            DataCell(Text(code)),
            DataCell(Text(label)),
            const DataCell(Text('')),
            const DataCell(Text('')),
            DataCell(Text(rate)),
            DataCell(Text(_money(cost))),
            const DataCell(Text('')),
          ],
        );
    final rows = <DataRow>[];
    if (index == 1) {
      final stepOne = section.lines
          .where((item) {
            final match = RegExp(r'^2\.(\d+)$').firstMatch(item.code);
            return match != null && int.parse(match[1]!) <= 13;
          })
          .fold<double>(0, (sum, item) => sum + item.cost);
      rows.add(line('2.27', 'Sub-total from Step 1', stepOne));
      rows.add(
        line('2.28', 'Sub-total associated items', section.subtotal - stepOne),
      );
    } else {
      rows.add(
        line(
          ['1.04', '', '3.26', '4.05', '5.11'][index],
          'Sub-total',
          section.subtotal,
        ),
      );
    }
    if (index > 0) {
      final marginCode = ['', '2.29', '3.27', '4.06', '5.12'][index];
      final percent = section.subtotal == 0
          ? 0.0
          : section.margin / section.subtotal * 100;
      rows.add(
        line(
          marginCode,
          'Margin',
          section.margin,
          rate: '${_number(percent)}%',
        ),
      );
      rows.add(
        line(
          ['', '2.30', '3.28', '4.07', '5.13'][index],
          'Section total',
          section.total,
        ),
      );
    }
    if (index < 4) {
      final tons = index == 3 ? report.purlinTons : report.steelTons;
      final rate = tons == 0 ? 0.0 : section.total / tons;
      rows.add(
        DataRow(
          cells: [
            DataCell(Text(['1.05', '2.31', '3.29', '4.08'][index])),
            const DataCell(Text('Rate per ton')),
            DataCell(Text(_number(tons))),
            const DataCell(Text('Ton')),
            DataCell(Text(_money(rate))),
            const DataCell(Text('')),
            const DataCell(Text('')),
          ],
        ),
      );
    }
    return rows;
  }
}
