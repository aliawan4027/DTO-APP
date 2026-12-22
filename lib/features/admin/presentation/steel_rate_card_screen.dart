import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/sidebar_nav.dart';
import '../../../core/widgets/page_heading.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/providers/steel_providers.dart';
import '../../../domain/steel/steel_section.dart';
import 'widgets/edit_steel_section_dialog.dart';
import 'widgets/add_steel_section_dialog.dart';

class SteelRateCardScreen extends ConsumerStatefulWidget {
  const SteelRateCardScreen({super.key});

  @override
  ConsumerState<SteelRateCardScreen> createState() =>
      _SteelRateCardScreenState();
}

class _SteelRateCardScreenState extends ConsumerState<SteelRateCardScreen> {
  final _searchController = TextEditingController();
  String? _matTypeFilter;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sectionsAsync = ref.watch(steelSectionsProvider);

    return AppShell(
      sidebarItems: const [
        SidebarItem(label: 'Users', icon: Icons.people, route: '/admin'),
        SidebarItem(
          label: 'Steel Rate Card',
          icon: Icons.table_chart,
          route: '/admin/steel-rate-card',
        ),
        SidebarItem(
          label: 'Purlins Section Management',
          icon: Icons.view_column,
          route: '/admin/purlin-sections',
        ),
        SidebarItem(
          label: 'Cost Matrix',
          icon: Icons.price_change_outlined,
          route: '/admin/cost-matrix',
        ),
        SidebarItem(
          label: 'Settings',
          icon: Icons.settings,
          route: '/admin/settings',
        ),
      ],
      currentRoute: '/admin/steel-rate-card',
      disableScroll: true,
      child: sectionsAsync.when(
        data: (sections) => _buildContent(sections),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text('Error: $error', style: AppTheme.bodyMedium)),
      ),
    );
  }

  Widget _buildContent(List<SteelSection> allSections) {
    // Filter sections
    final filteredSections = allSections.where((section) {
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!section.designation.toLowerCase().contains(query) &&
            !section.matType.toLowerCase().contains(query)) {
          return false;
        }
      }

      if (_matTypeFilter != null && section.matType != _matTypeFilter) {
        return false;
      }

      return true;
    }).toList();

    // Get unique material types for filter
    final matTypes = allSections.map((s) => s.matType).toSet().toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Page heading
        PageHeading(
          eyebrow: 'ADMIN PORTAL',
          title: 'Steel Rate Card Management',
          subtitle:
              '${filteredSections.length} of ${allSections.length} steel sections • Edit rates and values',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: () => _showBulkImportDialog(context),
                icon: const Icon(Icons.upload, size: 18),
                label: const Text('Bulk Import'),
              ),
              const SizedBox(width: AppTheme.spacing12),
              ElevatedButton.icon(
                onPressed: () => _showAddSectionDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Entry'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.spacing24),

        // Info banner
        Container(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.primaryBlue),
              const SizedBox(width: AppTheme.spacing12),
              Expanded(
                child: Text(
                  'These values affect all Steel Tonnage Calculator entries. Changes will be reflected immediately in user calculations.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.spacing16),

        // Toolbar
        Container(
          padding: const EdgeInsets.all(AppTheme.spacing16),
          decoration: AppTheme.cardDecoration,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search by designation or material type...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: AppTheme.spacing12),
              DropdownButton<String?>(
                value: _matTypeFilter,
                hint: const Text('Material Type'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Types')),
                  ...matTypes.map(
                    (type) => DropdownMenuItem(value: type, child: Text(type)),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _matTypeFilter = value;
                  });
                },
              ),
              const SizedBox(width: AppTheme.spacing12),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                    _matTypeFilter = null;
                  });
                },
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.spacing16),

        // Steel sections table
        Expanded(
          child: Container(
            decoration: AppTheme.cardDecoration,
            child: filteredSections.isEmpty
                ? EmptyState(
                    icon: Icons.table_chart_outlined,
                    title: 'No steel sections found',
                    subtitle: 'Try adjusting your filters',
                  )
                : _buildSectionsTable(filteredSections),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionsTable(List<SteelSection> sections) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(AppColors.tableHeader),
                dataRowColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.hovered)) {
                    return AppColors.tableRowHover;
                  }
                  return null;
                }),
                columnSpacing: 32, // More spacing between columns
                horizontalMargin: 24, // Better margins
                headingRowHeight: 64, // Taller header for multi-line text
                dataRowMinHeight: 52, // Taller data rows
                dataRowMaxHeight: 72,
                columns: [
                  DataColumn(
                    label: SizedBox(
                      width: 50,
                      child: Text(
                        'SR#',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 140,
                      child: Text('DESIGNATION', style: AppTheme.tableHeader),
                    ),
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 85,
                      child: Text(
                        'MASS\n(kg/m)',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 95,
                      child: Text(
                        'AREA\n(m²/m)',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 85,
                      child: Text(
                        'AREA\n(m²/t)',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 120,
                      child: Text(
                        'AVAILABLE\nLENGTHS',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 100,
                      child: Text(
                        'RATE\n(\$/t)',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 95,
                      child: Text(
                        'C/W\nMARK UP\n(\$/t)',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 85,
                      child: Text(
                        'MARK UP\n%',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 85,
                      child: Text(
                        'MARK UP\n\$',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 100,
                      child: Text(
                        'MATERIAL\nTYPE',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 90,
                      child: Text(
                        'ACTIONS',
                        style: AppTheme.tableHeader,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
                rows: sections.asMap().entries.map((entry) {
                  final index = entry.key;
                  final section = entry.value;

                  // Calculate surface area per tonne (m²/t)
                  final areaPerTonne = section.kgPerM > 0
                      ? (section.areaPerM / section.kgPerM) * 1000
                      : 0.0;

                  // Keep the shown markup aligned with steel calculations.
                  final markUpPercent = SteelSection.markUpPercent;
                  final cwMarkUp = section.markUpDollarPerTonne;
                  final markUpDollar = section.markUpDollarPerTonne;

                  return DataRow(
                    cells: [
                      DataCell(
                        Center(
                          child: Text(
                            '${index + 1}',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 120,
                          child: Text(
                            section.designation,
                            style: AppTheme.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 70,
                          child: Text(
                            section.kgPerM.toStringAsFixed(2),
                            style: AppTheme.bodySmall,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 80,
                          child: Text(
                            section.areaPerM.toStringAsFixed(3),
                            style: AppTheme.bodySmall,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 70,
                          child: Text(
                            areaPerTonne.toStringAsFixed(2),
                            style: AppTheme.bodySmall,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 100,
                          child: Text(
                            '6, 9, 12', // Default lengths
                            style: AppTheme.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 90,
                          child: Text(
                            '\$${section.ratePerTonne.toStringAsFixed(2)}',
                            style: AppTheme.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.success,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 80,
                          child: Text(
                            '\$${cwMarkUp.toStringAsFixed(2)}',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 70,
                          child: Text(
                            '${markUpPercent.toStringAsFixed(1)}%',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 70,
                          child: Text(
                            '\$${markUpDollar.toStringAsFixed(2)}',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 90,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _getMatTypeColor(
                                  section.matType,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: _getMatTypeColor(
                                    section.matType,
                                  ).withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                section.matType,
                                style: AppTheme.caption.copyWith(
                                  color: _getMatTypeColor(section.matType),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 80,
                          child: Center(
                            child: IconButton(
                              icon: const Icon(Icons.edit, size: 18),
                              onPressed: () =>
                                  _showEditDialog(context, section),
                              tooltip: 'Edit',
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        );
      },
    );
  }

  Color _getMatTypeColor(String matType) {
    switch (matType) {
      case 'BHP':
        return AppColors.primaryBlue;
      case 'WB':
        return AppColors.success;
      case 'WC':
        return Colors.purple;
      case 'PL':
        return Colors.orange;
      case 'RHS&Pipe':
        return Colors.teal;
      default:
        return AppColors.textSecondary;
    }
  }

  void _showBulkImportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => _BulkImportDialog(
        onImport: (sections) async {
          int successCount = 0;
          int errorCount = 0;

          for (final section in sections) {
            try {
              // upsert automatically handles duplicates (updates if exists, creates if not)
              await ref
                  .read(steelSectionsControllerProvider)
                  .updateSection(section);
              successCount++;
            } catch (e) {
              errorCount++;
            }
          }

          if (context.mounted) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '✅ Imported $successCount sections${errorCount > 0 ? ' • $errorCount failed' : ''}',
                ),
                backgroundColor: errorCount > 0
                    ? AppColors.warning
                    : AppColors.success,
              ),
            );
          }
        },
      ),
    );
  }

  void _showAddSectionDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddSteelSectionDialog(
        onSave: (newSection) async {
          try {
            await ref
                .read(steelSectionsControllerProvider)
                .updateSection(newSection);
            if (context.mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Steel section added successfully'),
                ),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                  backgroundColor: AppColors.danger,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _showEditDialog(BuildContext context, SteelSection section) {
    showDialog(
      context: context,
      builder: (context) => EditSteelSectionDialog(
        section: section,
        onSave: (updatedSection) async {
          try {
            await ref
                .read(steelSectionsControllerProvider)
                .updateSection(updatedSection);
            if (context.mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Steel section updated successfully'),
                ),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                  backgroundColor: AppColors.danger,
                ),
              );
            }
          }
        },
      ),
    );
  }
}

class _BulkImportDialog extends StatefulWidget {
  final Function(List<SteelSection>) onImport;

  const _BulkImportDialog({required this.onImport});

  @override
  State<_BulkImportDialog> createState() => _BulkImportDialogState();
}

class _BulkImportDialogState extends State<_BulkImportDialog> {
  final _textController = TextEditingController();
  List<SteelSection>? _parsedSections;
  String? _errorMessage;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _parseData() {
    setState(() {
      _errorMessage = null;
      _parsedSections = null;
    });

    try {
      final data = _textController.text.trim();
      if (data.isEmpty) {
        setState(() {
          _errorMessage = 'Please paste your data';
        });
        return;
      }

      final sections = <SteelSection>[];
      final lines = data.split('\n');

      for (final line in lines) {
        if (line.trim().isEmpty) continue;

        try {
          // Split by tabs (Excel paste format)
          final parts = line.split('\t');

          // Need at least: Designation, Mass, Area
          if (parts.length < 3) continue;

          final designation = parts[0].trim();
          if (designation.isEmpty) continue;

          // Skip header row
          if (designation.toLowerCase().contains('designation')) continue;

          final mass = double.tryParse(parts[1].trim());
          final area = double.tryParse(parts[2].trim());

          if (mass == null || area == null) continue;

          // Try to get Rate from column 12 (Rate) or column 5 (RATE ON JUL 2025)
          double? rate;
          if (parts.length > 12 && parts[12].trim().isNotEmpty) {
            rate = double.tryParse(parts[12].trim());
          }
          if (rate == null && parts.length > 5 && parts[5].trim().isNotEmpty) {
            rate = double.tryParse(parts[5].trim());
          }

          // Material Type is last column (or second to last if empty last)
          String matType = 'BHP';
          if (parts.length > 13 && parts[13].trim().isNotEmpty) {
            matType = parts[13].trim();
          } else if (parts.length > 12 &&
              parts[parts.length - 1].trim().isNotEmpty) {
            final lastCol = parts[parts.length - 1].trim();
            // Check if it looks like a material type (not a number)
            if (double.tryParse(lastCol) == null && lastCol.length < 20) {
              matType = lastCol;
            }
          }

          sections.add(
            SteelSection(
              designation: designation,
              kgPerM: mass,
              areaPerM: area,
              matType: matType,
              ratePerTonne: rate ?? 1836.0,
            ),
          );
        } catch (e) {
          // Skip invalid lines
          continue;
        }
      }

      if (sections.isEmpty) {
        setState(() {
          _errorMessage =
              'No valid data found. Make sure you copied the right columns from Excel.';
        });
      } else {
        setState(() {
          _parsedSections = sections;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error parsing data: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacing24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.upload, color: AppColors.primaryBlue, size: 28),
                  const SizedBox(width: AppTheme.spacing12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bulk Import Steel Sections',
                          style: AppTheme.heading3,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Paste Excel data (tab-separated)',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacing16),

              // Instructions
              Container(
                padding: const EdgeInsets.all(AppTheme.spacing12),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(
                    color: AppColors.primaryBlue.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.primaryBlue,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'How to use:',
                          style: AppTheme.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '1. Open Excel file with steel sections\n'
                      '2. Select ALL columns (Designation to Mat Type)\n'
                      '3. Copy rows (Ctrl+C) - including or excluding header\n'
                      '4. Paste below (Ctrl+V)\n'
                      '5. Click "Parse & Preview"\n'
                      '6. Review count and click "Import All"',
                      style: AppTheme.caption.copyWith(
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacing16),

              // Text input
              Expanded(
                child: TextField(
                  controller: _textController,
                  maxLines: null,
                  expands: true,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  decoration: const InputDecoration(
                    hintText:
                        'Paste Excel rows here (with all columns from Designation to Mat Type)...\n\n'
                        'Columns expected:\n'
                        'Designation | Mass | Surface Area | ... | Rate | Mat Type\n\n'
                        'Empty Price Increase Date columns are OK - will be skipped.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacing12),

              // Error message
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacing12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: AppColors.danger,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: AppTheme.bodySmall.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Success preview
              if (_parsedSections != null)
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacing12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: AppColors.success,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '✅ Found ${_parsedSections!.length} valid steel sections ready to import',
                          style: AppTheme.bodySmall.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: AppTheme.spacing16),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: AppTheme.spacing12),
                  if (_parsedSections == null)
                    ElevatedButton.icon(
                      onPressed: _parseData,
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Parse & Preview'),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => widget.onImport(_parsedSections!),
                      icon: const Icon(Icons.upload, size: 18),
                      label: Text('Import ${_parsedSections!.length} Sections'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
