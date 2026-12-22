import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/sidebar_nav.dart';
import '../../../core/widgets/page_heading.dart';
import '../../../core/providers/purlin_section_providers.dart';
import '../../../domain/purlins/purlin_section.dart';
import 'widgets/add_purlin_section_dialog.dart';
import 'widgets/edit_purlin_section_dialog.dart';

class PurlinSectionManagementScreen extends ConsumerStatefulWidget {
  const PurlinSectionManagementScreen({super.key});

  @override
  ConsumerState<PurlinSectionManagementScreen> createState() =>
      _PurlinSectionManagementScreenState();
}

class _PurlinSectionManagementScreenState
    extends ConsumerState<PurlinSectionManagementScreen> {
  final _searchController = TextEditingController();
  String? _baseFilter;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sectionsAsync = ref.watch(purlinSectionsProvider);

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
      currentRoute: '/admin/purlin-sections',
      disableScroll: true,
      child: sectionsAsync.when(
        data: (sections) => _buildContent(sections),
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading purlin sections...'),
            ],
          ),
        ),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: AppColors.danger),
                const SizedBox(height: 16),
                Text('Error Loading Purlin Sections', style: AppTheme.heading3),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  style: AppTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    ref.invalidate(purlinSectionsProvider);
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(List<PurlinSection> allSections) {
    // Filter sections
    final filteredSections = allSections.where((section) {
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!section.section.toLowerCase().contains(query) &&
            !section.descript.toLowerCase().contains(query) &&
            !section.base.toLowerCase().contains(query) &&
            !section.sortBase.toLowerCase().contains(query)) {
          return false;
        }
      }

      if (_baseFilter != null && section.base != _baseFilter) {
        return false;
      }

      return true;
    }).toList();

    // Get unique bases for filter
    final bases = allSections.map((s) => s.base).toSet().toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Page heading
        PageHeading(
          eyebrow: 'ADMIN PORTAL',
          title: 'Purlins Section Management',
          subtitle:
              '${filteredSections.length} of ${allSections.length} purlin sections • Manage rates and values',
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
                  'These purlin section values are used in Purlins Calculator. Changes will be reflected immediately.',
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
                    hintText: 'Search by section, description, or base...',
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
              const SizedBox(width: AppTheme.spacing16),
              DropdownButton<String?>(
                value: _baseFilter,
                hint: const Text('All Bases'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Bases')),
                  ...bases.map((base) {
                    return DropdownMenuItem(value: base, child: Text(base));
                  }),
                ],
                onChanged: (value) {
                  setState(() {
                    _baseFilter = value;
                  });
                },
              ),
              const SizedBox(width: AppTheme.spacing16),
              if (_searchQuery.isNotEmpty || _baseFilter != null)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _searchQuery = '';
                      _baseFilter = null;
                    });
                  },
                  icon: const Icon(Icons.clear, size: 18),
                  label: const Text('Clear'),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.spacing16),

        // Data table
        Expanded(
          child: Container(
            decoration: AppTheme.cardDecoration,
            child: filteredSections.isEmpty
                ? Center(
                    child: Text(
                      _searchQuery.isEmpty && _baseFilter == null
                          ? 'No purlin sections found. Click "Add Entry" or "Bulk Import" to get started.'
                          : 'No purlin sections match your filters.',
                      style: AppTheme.bodyMedium,
                    ),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: _buildDataTable(filteredSections),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildDataTable(List<PurlinSection> sections) {
    return DataTable(
      headingRowHeight: 56,
      dataRowMinHeight: 48,
      dataRowMaxHeight: 52,
      horizontalMargin: 24,
      columnSpacing: 16,
      headingRowColor: WidgetStateProperty.all(AppColors.primaryBlue),
      dataTextStyle: AppTheme.bodyMedium,
      columns: const [
        DataColumn(
          label: Expanded(
            child: Text(
              'SECTION',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontSize: 13,
              ),
            ),
          ),
        ),
        DataColumn(
          label: Expanded(
            child: Text(
              'DESCRIPT',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontSize: 13,
              ),
            ),
          ),
        ),
        DataColumn(
          label: Text(
            'KGM',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          numeric: true,
        ),
        DataColumn(
          label: Text(
            'M2M',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          numeric: true,
        ),
        DataColumn(
          label: Text(
            'LM Rate',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          numeric: true,
        ),
        DataColumn(
          label: Text(
            'BASE',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
        ),
        DataColumn(
          label: Text(
            'Sort Base',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
        ),
        DataColumn(
          label: Text(
            'LM/T',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          numeric: true,
        ),
        DataColumn(
          label: Text(
            'Vendor Rate',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          numeric: true,
        ),
        DataColumn(
          label: Text(
            'Cost per LM',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          numeric: true,
        ),
        DataColumn(
          label: Text(
            'ACTIONS',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
        ),
      ],
      rows: sections.map((section) {
        return DataRow(
          cells: [
            DataCell(Text(section.section)),
            DataCell(Text(section.descript)),
            DataCell(Text(section.kgm.toStringAsFixed(2))),
            DataCell(Text(section.m2m.toStringAsFixed(2))),
            DataCell(Text(section.lmRate.toStringAsFixed(2))),
            DataCell(Text(section.base)),
            DataCell(Text(section.sortBase)),
            DataCell(Text(section.lmPerT.toStringAsFixed(2))),
            DataCell(Text(section.metrollRatePerT.toStringAsFixed(2))),
            DataCell(Text(section.costPerLm.toStringAsFixed(2))),
            DataCell(
              IconButton(
                icon: const Icon(Icons.edit, size: 18),
                onPressed: () => _showEditSectionDialog(context, section),
                tooltip: 'Edit',
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  void _showAddSectionDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const AddPurlinSectionDialog(),
    );
  }

  void _showEditSectionDialog(BuildContext context, PurlinSection section) {
    showDialog(
      context: context,
      builder: (context) => EditPurlinSectionDialog(section: section),
    );
  }

  void _showBulkImportDialog(BuildContext context) {
    final textController = TextEditingController();
    List<PurlinSection>? parsedSections;
    String? errorMessage;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return Dialog(
            child: Container(
              width: 900,
              height: 700,
              padding: const EdgeInsets.all(AppTheme.spacing24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      Icon(
                        Icons.upload,
                        color: AppColors.primaryBlue,
                        size: 28,
                      ),
                      const SizedBox(width: AppTheme.spacing12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bulk Import Purlin Sections',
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
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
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
                          '1. Open Excel file with purlin sections\n'
                          '2. Select ALL columns (SECTION to Cost per LM)\n'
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
                      controller: textController,
                      maxLines: null,
                      expands: true,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                      decoration: const InputDecoration(
                        hintText:
                            'Paste Excel rows here (with all columns)...\n\n'
                            'Columns expected:\n'
                            'SECTION | DESCRIPT | KGM | M2M | LM Rate | BASE | Sort Base | LM/T | Vendor Rate | Cost per LM',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacing12),

                  // Error message
                  if (errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacing12),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusCard,
                        ),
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
                              errorMessage!,
                              style: AppTheme.bodySmall.copyWith(
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Success preview
                  if (parsedSections != null)
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacing12),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusCard,
                        ),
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
                              '✅ Found ${parsedSections!.length} valid purlin sections ready to import',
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
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: AppTheme.spacing12),
                      if (parsedSections == null)
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              errorMessage = null;
                              parsedSections = null;
                            });

                            final text = textController.text.trim();
                            if (text.isEmpty) {
                              setState(() {
                                errorMessage = 'Please paste Excel data';
                              });
                              return;
                            }

                            try {
                              final sections = _parseTextData(text);
                              setState(() {
                                parsedSections = sections;
                                errorMessage = null;
                              });
                            } catch (e) {
                              setState(() {
                                errorMessage = 'Parse error: $e';
                              });
                            }
                          },
                          icon: const Icon(Icons.preview, size: 18),
                          label: const Text('Parse & Preview'),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(purlinSectionRepositoryProvider)
                                  .batchImport(parsedSections!);

                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Successfully imported ${parsedSections!.length} purlin sections',
                                    ),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                setState(() {
                                  errorMessage = 'Import failed: $e';
                                });
                              }
                            }
                          },
                          icon: const Icon(Icons.cloud_upload, size: 18),
                          label: const Text('Import All'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<PurlinSection> _parseTextData(String text) {
    final lines = text
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      throw Exception('No data found');
    }

    final sections = <PurlinSection>[];
    int startIndex = 0;

    // Check if first row is header
    final firstLine = lines[0].toLowerCase();
    if (firstLine.contains('section') || firstLine.contains('descript')) {
      startIndex = 1; // Skip header
    }

    for (var i = startIndex; i < lines.length; i++) {
      try {
        // Split by tabs OR multiple spaces
        final parts = lines[i]
            .split(RegExp(r'\t+|\s{2,}'))
            .map((p) => p.trim())
            .where((p) => p.isNotEmpty)
            .toList();

        // Need at least 10 columns (can have more, we'll ignore extras)
        if (parts.length < 10) {
          throw Exception(
            'Expected at least 10 columns, found ${parts.length}. Line: "${lines[i]}"',
          );
        }

        // Helper to clean and parse numbers
        double parseNumber(String value) {
          if (value.trim().isEmpty) return 0.0;
          final cleaned = value
              .trim()
              .replaceAll('\$', '') // Remove dollar signs
              .replaceAll(',', '') // Remove commas
              .replaceAll(
                RegExp(r'[^\d.-]'),
                '',
              ); // Keep only digits, decimal, and minus
          return double.tryParse(cleaned) ?? 0.0;
        }

        final section = PurlinSection(
          id: '',
          section: parts[0].trim(),
          descript: parts[1].trim(),
          kgm: parseNumber(parts[2]),
          m2m: parseNumber(parts[3]),
          lmRate: parseNumber(parts[4]),
          base: parts[5].trim(),
          sortBase: parts[6].trim(),
          lmPerT: parts.length > 7 ? parseNumber(parts[7]) : 0.0,
          metrollRatePerT: parts.length > 8 ? parseNumber(parts[8]) : 0.0,
          costPerLm: parts.length > 9 ? parseNumber(parts[9]) : 0.0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        sections.add(section);
      } catch (e) {
        // Show detailed error for first few rows, then skip
        if (i < startIndex + 5) {
          throw Exception('Row ${i + 1}: $e');
        }
        // Skip problematic rows after first few
        continue;
      }
    }

    if (sections.isEmpty) {
      throw Exception('No valid sections parsed. Check data format.');
    }

    return sections;
  }
}
