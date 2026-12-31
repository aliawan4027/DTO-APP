import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_section.dart';
import '../../../../domain/steel/steel_calculator.dart';
import '../../../../domain/steel/calculated_row.dart';

/// Excel-style row for saved steel entries - single row with all columns
class SavedSteelRow extends ConsumerWidget {
  final SteelRow row;
  final int index;
  final int rowNumber;
  final String projectKey;
  final Function(SteelRow) onUpdate;
  final VoidCallback onDelete;
  final Map<String, double>? projectRates;

  const SavedSteelRow({
    super.key,
    required this.row,
    required this.index,
    required this.rowNumber,
    required this.projectKey,
    required this.onUpdate,
    required this.onDelete,
    this.projectRates,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(steelSectionsProvider);
    final ratesAsync = ref.watch(steelRatesProvider(projectKey));

    return sectionsAsync.when(
      data: (sections) => ratesAsync.when(
        data: (rates) {
          final sectionName = row.inputs[SteelRow.steelSection] ?? '';
          final section = sections.cast<SteelSection?>().firstWhere(
            (s) => s?.designation == sectionName,
            orElse: () => null,
          );

          // Calculate with project-specific rates
          final calculated = SteelCalculator.calculate(
            inputs: row.inputs,
            section: section,
            rates: rates,
            projectRates: projectRates,
          );

          return _buildDataRow(context, calculated);
        },
        loading: () => _buildLoadingRow(context),
        error: (e, st) => _buildErrorRow(context, e),
      ),
      loading: () => _buildLoadingRow(context),
      error: (e, st) => _buildErrorRow(context, e),
    );
  }

  String _formatValue(dynamic value) {
    if (value == null || value.toString() == 'CHECK') return '';
    return NumberFormatter.fmt(value);
  }

  Widget _buildDataRow(BuildContext context, CalculatedRow calculated) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cellStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(fontSize: 11);

    // Extract all values matching table structure
    final memberId = row.inputs[SteelRow.memberId] ?? '';
    final drgNo = row.inputs[SteelRow.drgNo] ?? '';
    final section = row.inputs[SteelRow.steelSection] ?? '';
    final treatment = row.inputs[SteelRow.treatment] ?? '';
    final qty = row.inputs[SteelRow.qty] ?? '';
    final unitLength = row.inputs[SteelRow.unitLength] ?? '';
    final comments = row.inputs[SteelRow.comments] ?? '';

    // Calculated values (1-20 from blue table)
    final matType = calculated.matType;
    final sLength = _formatValue(calculated.sLength);
    final kgPerM = _formatValue(calculated.kgPerM);
    final areaPerM = _formatValue(calculated.areaPerM);
    final mass = _formatValue(calculated.mass);
    final surfaceArea = _formatValue(calculated.surfaceArea);
    final massIncW = _formatValue(calculated.massIncW);
    final lm = _formatValue(calculated.lm);
    final materialCost = _formatValue(calculated.materialCostTotal);
    final boltsCost = _formatValue(calculated.boltsCost);
    final processingCost = _formatValue(calculated.processingCost);
    final totalHours = _formatValue(calculated.totalHours);
    final fabricationCost = _formatValue(calculated.fabricationCost);
    final coat1 = _formatValue(calculated.coat1);
    final coat2 = _formatValue(calculated.coat2);
    final coat3 = _formatValue(calculated.coat3);
    final galv = _formatValue(calculated.galv);
    final indirectCosts = _formatValue(calculated.indirectCosts);
    final deliveryLoad = _formatValue(calculated.deliveryLoad);
    final costTotal = _formatValue(calculated.costTotal);

    // Column widths matching header - slightly increased
    final columnWidths = [
      40.0,
      75.0,
      60.0,
      95.0,
      65.0,
      50.0,
      55.0,
      55.0,
      55.0,
      55.0,
      60.0,
      60.0,
      60.0,
      65.0,
      55.0,
      65.0,
      55.0,
      65.0,
      50.0,
      65.0,
      60.0,
      60.0,
      60.0,
      55.0,
      65.0,
      60.0,
      60.0,
      90.0,
      60.0,
    ];

    final cellData = [
      rowNumber.toString(), // Sr# - row number
      memberId,
      drgNo,
      section,
      treatment,
      qty,
      unitLength,
      // Calculated fields
      matType,
      sLength,
      kgPerM,
      areaPerM,
      mass,
      surfaceArea,
      massIncW,
      lm,
      materialCost,
      boltsCost,
      processingCost,
      totalHours,
      fabricationCost,
      coat1,
      coat2,
      coat3,
      galv,
      indirectCosts,
      deliveryLoad,
      costTotal,
      comments, // Comments after Cost
    ];

    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: index.isEven
            ? (isDark
                  ? const Color(0xFF0f172a)
                  : const Color(0xFFf0f9ff)) // Light blue for even rows
            : (isDark
                  ? const Color(0xFF1e293b)
                  : Colors.white), // White for odd rows
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF33404c) : const Color(0xFFbfdbfe),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: List.generate(cellData.length + 1, (i) {
          if (i == cellData.length) {
            // Actions column
            return _buildActionsCell(context, columnWidths[i], isDark);
          }

          final cellValue = cellData[i];
          final width = columnWidths[i];

          // Sr# (row number) special rendering - centered
          if (i == 0) {
            return _buildSerialNumberCell(context, cellValue, width, isDark);
          }

          return _buildTextCell(context, cellValue, width, cellStyle, isDark);
        }),
      ),
    );
  }

  Widget _buildSerialNumberCell(
    BuildContext context,
    String number,
    double width,
    bool isDark,
  ) {
    return Container(
      width: width,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: isDark ? const Color(0xFF33404c) : const Color(0xFFe5e7eb),
            width: 1,
          ),
        ),
      ),
      child: Text(
        number,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Color(0xFF3b82f6),
        ),
      ),
    );
  }

  Widget _buildTextCell(
    BuildContext context,
    String value,
    double width,
    TextStyle? style,
    bool isDark,
  ) {
    return SafeTooltip(
      message: value, // Show complete value on hover
      waitDuration: const Duration(milliseconds: 500),
      child: Container(
        width: width,
        alignment: Alignment.center, // Center aligned
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(
              color: isDark ? const Color(0xFF33404c) : const Color(0xFFe5e7eb),
              width: 1,
            ),
          ),
        ),
        child: Text(
          value,
          style: style?.copyWith(
            fontSize: 9,
            fontWeight: FontWeight.w600, // Bold text
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildActionsCell(BuildContext context, double width, bool isDark) {
    return Container(
      width: width,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.edit, size: 13),
            onPressed: () => _showEditDialog(context),
            tooltip: 'Edit',
            padding: const EdgeInsets.all(2),
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
          ),
          IconButton(
            icon: const Icon(Icons.delete, size: 13, color: AppColors.danger),
            onPressed: onDelete,
            tooltip: 'Delete',
            padding: const EdgeInsets.all(2),
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    // Create controllers with current values
    final controllers = {
      SteelRow.memberId: TextEditingController(
        text: row.inputs[SteelRow.memberId] ?? '',
      ),
      SteelRow.drgNo: TextEditingController(
        text: row.inputs[SteelRow.drgNo] ?? '',
      ),
      SteelRow.steelSection: TextEditingController(
        text: row.inputs[SteelRow.steelSection] ?? '',
      ),
      SteelRow.qty: TextEditingController(text: row.inputs[SteelRow.qty] ?? ''),
      SteelRow.unitLength: TextEditingController(
        text: row.inputs[SteelRow.unitLength] ?? '',
      ),
      SteelRow.comments: TextEditingController(
        text: row.inputs[SteelRow.comments] ?? '',
      ),
      SteelRow.summaryGroup: TextEditingController(
        text: row.inputs[SteelRow.summaryGroup] ?? '',
      ),
    };

    String selectedTreatment = row.inputs[SteelRow.treatment] ?? '';

    showDialog(
      context: context,
      builder: (context) => Consumer(
        builder: (context, ref, child) {
          final sectionsAsync = ref.watch(steelSectionsProvider);

          return sectionsAsync.when(
            data: (sections) => StatefulBuilder(
              builder: (context, setState) => AlertDialog(
                title: const Text('Edit Entry'),
                content: SingleChildScrollView(
                  child: SizedBox(
                    width: 500,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildEditField(
                          'Member ID',
                          controllers[SteelRow.memberId]!,
                        ),
                        const SizedBox(height: 12),
                        _buildEditField('Drg No', controllers[SteelRow.drgNo]!),
                        const SizedBox(height: 12),
                        _buildSectionAutocomplete(
                          controllers[SteelRow.steelSection]!,
                          sections,
                        ),
                        const SizedBox(height: 12),
                        _buildTreatmentDropdown(selectedTreatment, (value) {
                          setState(() => selectedTreatment = value ?? '');
                        }),
                        const SizedBox(height: 12),
                        _buildEditField('QTY', controllers[SteelRow.qty]!),
                        const SizedBox(height: 12),
                        _buildEditField(
                          'Unit Length',
                          controllers[SteelRow.unitLength]!,
                        ),
                        const SizedBox(height: 12),
                        _buildEditField(
                          'Comments',
                          controllers[SteelRow.comments]!,
                        ),
                        const SizedBox(height: 12),
                        _buildEditField(
                          'Summary group',
                          controllers[SteelRow.summaryGroup]!,
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      for (final controller in controllers.values) {
                        controller.dispose();
                      }
                      Navigator.of(context).pop();
                    },
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      // Create updated row with new values
                      final updatedInputs = <String, String>{
                        ...row.inputs,
                        SteelRow.memberId: controllers[SteelRow.memberId]!.text,
                        SteelRow.drgNo: controllers[SteelRow.drgNo]!.text,
                        SteelRow.steelSection:
                            controllers[SteelRow.steelSection]!.text,
                        SteelRow.treatment: selectedTreatment,
                        SteelRow.qty: controllers[SteelRow.qty]!.text,
                        SteelRow.unitLength:
                            controllers[SteelRow.unitLength]!.text,
                        SteelRow.comments: controllers[SteelRow.comments]!.text,
                        SteelRow.summaryGroup:
                            controllers[SteelRow.summaryGroup]!.text.trim(),
                      };

                      final updatedRow = row.copyWith(
                        inputs: updatedInputs,
                        updatedAt: DateTime.now(),
                      );

                      onUpdate(updatedRow);

                      for (final controller in controllers.values) {
                        controller.dispose();
                      }
                      Navigator.of(context).pop();

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Entry updated successfully'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
            loading: () => const AlertDialog(
              content: Center(child: CircularProgressIndicator()),
            ),
            error: (e, st) => AlertDialog(
              title: const Text('Error'),
              content: Text('Failed to load sections: $e'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionAutocomplete(
    TextEditingController controller,
    List<SteelSection> sections,
  ) {
    return Autocomplete<String>(
      initialValue: TextEditingValue(text: controller.text),
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text.isEmpty) {
          return sections.map((s) => s.designation);
        }
        final searchLower = textEditingValue.text.toLowerCase();
        return sections
            .where((s) => s.designation.toLowerCase().contains(searchLower))
            .map((s) => s.designation);
      },
      onSelected: (String selection) {
        controller.text = selection;
      },
      fieldViewBuilder: (context, fieldController, focusNode, onSubmit) {
        fieldController.text = controller.text;
        fieldController.addListener(() {
          controller.text = fieldController.text;
        });

        return TextField(
          controller: fieldController,
          focusNode: focusNode,
          decoration: const InputDecoration(
            labelText: 'Steel Section',
            border: OutlineInputBorder(),
            suffixIcon: Icon(Icons.search),
            isDense: true,
          ),
        );
      },
    );
  }

  Widget _buildTreatmentDropdown(
    String currentValue,
    Function(String?) onChanged,
  ) {
    final treatments = [
      ('', 'None'),
      ('1', '1 Coat'),
      ('2', '2 Coat'),
      ('3', '3 Coat'),
      ('g', 'Galv'),
      ('d', 'Double Dip'),
      ('f', 'Fire Rating'),
    ];

    return DropdownButtonFormField<String>(
      value: currentValue,
      decoration: const InputDecoration(
        labelText: 'Treatment',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      items: treatments.map((t) {
        return DropdownMenuItem(value: t.$1, child: Text(t.$2));
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildEditField(String label, TextEditingController controller) {
    // Check if this is comments field
    final isTextField =
        label.toLowerCase().contains('comment') ||
        label.toLowerCase().contains('summary group');

    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      keyboardType: isTextField
          ? TextInputType.text
          : const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: isTextField
          ? null
          : [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
    );
  }

  Widget _buildLoadingRow(BuildContext context) {
    return Container(
      height: 32,
      alignment: Alignment.center,
      child: const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  Widget _buildErrorRow(BuildContext context, Object error) {
    return Container(
      height: 32,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(
        'Error: $error',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: AppColors.danger, fontSize: 9),
      ),
    );
  }
}
