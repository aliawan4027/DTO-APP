import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/purlin_providers.dart';
import '../../../../core/utils/fraction_parser.dart';
import '../../../../domain/purlin/purlin_row.dart';
import '../../../../domain/purlins/purlin_section.dart';
import '../../../../domain/purlin/purlin_calculator.dart';
import '../../../../domain/purlin/calculated_purlin_row.dart';

/// Purlin table row - flat design matching Steel Tonnage
class PurlinTableRow extends ConsumerStatefulWidget {
  final PurlinRow row;
  final int index;
  final String projectKey;
  final Function(PurlinRow) onUpdate;
  final VoidCallback onDelete;
  final VoidCallback? onCopyRowDown;
  final VoidCallback? onCycleBuildingUp;
  final VoidCallback? onSaveAllRows;
  final Map<String, double>? projectSettings;

  const PurlinTableRow({
    super.key,
    required this.row,
    required this.index,
    required this.projectKey,
    required this.onUpdate,
    required this.onDelete,
    this.onCopyRowDown,
    this.onCycleBuildingUp,
    this.onSaveAllRows,
    this.projectSettings,
  });

  @override
  ConsumerState<PurlinTableRow> createState() => _PurlinTableRowState();
}

class _PurlinTableRowState extends ConsumerState<PurlinTableRow> {
  late Map<String, TextEditingController> _controllers;
  late Map<String, FocusNode> _focusNodes;
  late List<String> _fieldOrder;

  @override
  void initState() {
    super.initState();
    _fieldOrder = [
      PurlinRow.drg,
      PurlinRow.rev,
      PurlinRow.section,
      PurlinRow.qtyManual,
      PurlinRow.spacing,
      PurlinRow.span,
      PurlinRow.length,
    ];
    _initControllers();
    _initFocusNodes();
  }

  void _initControllers() {
    _controllers = {
      PurlinRow.drg: TextEditingController(
        text: widget.row.inputs[PurlinRow.drg] ?? '',
      ),
      PurlinRow.rev: TextEditingController(
        text: widget.row.inputs[PurlinRow.rev] ?? '',
      ),
      PurlinRow.section: TextEditingController(
        text: widget.row.inputs[PurlinRow.section] ?? '',
      ),
      PurlinRow.spacing: TextEditingController(
        text: widget.row.inputs[PurlinRow.spacing] ?? '',
      ),
      PurlinRow.span: TextEditingController(
        text: widget.row.inputs[PurlinRow.span] ?? '',
      ),
      PurlinRow.length: TextEditingController(
        text: widget.row.inputs[PurlinRow.length] ?? '',
      ),
      PurlinRow.qtyManual: TextEditingController(
        text: widget.row.inputs[PurlinRow.qtyManual] ?? '',
      ),
    };
  }

  void _initFocusNodes() {
    _focusNodes = {for (var f in _fieldOrder) f: FocusNode()};
  }

  @override
  void dispose() {
    for (final c in _controllers.values) c.dispose();
    for (final n in _focusNodes.values) n.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event, String currentField) {
    if (event is! KeyDownEvent) return;
    final idx = _fieldOrder.indexOf(currentField);

    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      if (idx < _fieldOrder.length - 1) {
        _focusNodes[_fieldOrder[idx + 1]]?.requestFocus();
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (idx > 0) {
        _focusNodes[_fieldOrder[idx - 1]]?.requestFocus();
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      widget.onCopyRowDown?.call();
    } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      widget.onCycleBuildingUp?.call();
    } else if (event.logicalKey == LogicalKeyboardKey.enter) {
      widget.onSaveAllRows?.call();
    }
  }

  void _updateInput(String field, String value) {
    // Fraction support for numeric fields
    if ((field == PurlinRow.length ||
            field == PurlinRow.spacing ||
            field == PurlinRow.span) &&
        value.contains('/')) {
      final parsed = FractionParser.parse(value);
      if (parsed != null) {
        final formatted = FractionParser.format(parsed, decimals: 2);
        _controllers[field]!.text = formatted;
        _controllers[field]!.selection = TextSelection.fromPosition(
          TextPosition(offset: formatted.length),
        );
        value = formatted;
      }
    }
    final updatedInputs = Map<String, String>.from(widget.row.inputs);
    updatedInputs[field] = value;
    widget.onUpdate(widget.row.copyWith(inputs: updatedInputs));
  }

  @override
  Widget build(BuildContext context) {
    final sectionsAsync = ref.watch(purlinSectionsProvider);
    // Preserve the input row while the section catalogue reloads. A missing
    // initial catalogue simply means calculated dimensions stay blank until
    // its first value arrives.
    final sections = sectionsAsync.valueOrNull ?? const <PurlinSection>[];
    final sectionName = widget.row.inputs[PurlinRow.section] ?? '';
    final section = sections.cast<PurlinSection?>().firstWhere(
      (s) => s?.section == sectionName,
      orElse: () => null,
    );

    final calculated = PurlinCalculator.calculateFromPurlinSection(
      inputs: widget.row.inputs,
      section: section,
      projectSettings: widget.projectSettings,
    );

    return _buildFlatRow(context, sections, calculated);
  }

  Widget _buildFlatRow(
    BuildContext context,
    List<PurlinSection> sections,
    CalculatedPurlinRow calculated,
  ) {
    final buildingLabel = widget.row.buildingLabel ?? '';

    return Column(
      children: [
        // Input row - all fields in one line
        Padding(
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Row(
            children: [
              // Index badge with building label
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primaryBlue,
                      AppColors.primaryBlue.withValues(alpha: 0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Build #',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (buildingLabel.isNotEmpty) ...[
                      SizedBox(height: 2),
                      Text(
                        buildingLabel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 12),
              // Input fields
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildTextField('Drg', PurlinRow.drg, width: 96),
                    _buildTextField('Rev', PurlinRow.rev, width: 72),
                    _buildSectionDropdown(sections, width: 170),
                    _buildTextField(
                      'Quantity',
                      PurlinRow.qtyManual,
                      width: 110,
                    ),
                    _buildTextField(
                      'Spacing (m)',
                      PurlinRow.spacing,
                      width: 120,
                    ),
                    _buildTextField('Span (m)', PurlinRow.span, width: 120),
                    _buildTextField('Length (m)', PurlinRow.length, width: 120),
                  ],
                ),
              ),
              // Delete button
              IconButton(
                onPressed: widget.onDelete,
                icon: Icon(Icons.delete_outline, size: 20),
                color: AppColors.danger,
                tooltip: 'Delete',
              ),
            ],
          ),
        ),
        // Calculated values table
        _buildCalculatedTable(calculated),
        SizedBox(height: 8),
      ],
    );
  }

  Widget _buildTextField(String label, String field, {double? width}) {
    final canContainLetters =
        field == PurlinRow.drg ||
        field == PurlinRow.rev ||
        field == PurlinRow.location ||
        field == PurlinRow.partNo;
    final acceptsFraction =
        field == PurlinRow.length ||
        field == PurlinRow.spacing ||
        field == PurlinRow.span;
    final isManualQuantity = field == PurlinRow.qtyManual;

    return SizedBox(
      width: width,
      child: KeyboardListener(
        focusNode: FocusNode(),
        onKeyEvent: (event) => _handleKeyEvent(event, field),
        child: TextFormField(
          controller: _controllers[field],
          focusNode: _focusNodes[field],
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(fontSize: 11),
            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: Colors.black, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: Colors.black, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: Colors.black, width: 2),
            ),
            isDense: true,
          ),
          style: TextStyle(fontSize: 13),
          keyboardType: canContainLetters
              ? TextInputType.text
              : const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: canContainLetters
              ? null
              : isManualQuantity
              ? [FilteringTextInputFormatter.digitsOnly]
              : acceptsFraction
              ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9./]'))]
              : [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          onChanged: (value) => _updateInput(field, value),
          onEditingComplete: () {
            if (acceptsFraction) {
              final value = _controllers[field]!.text;
              if (value.contains('/')) {
                final parsed = FractionParser.parse(value);
                if (parsed != null) {
                  final formatted = FractionParser.format(parsed, decimals: 2);
                  _controllers[field]!.text = formatted;
                  _updateInput(field, formatted);
                }
              }
            }
          },
        ),
      ),
    );
  }

  Widget _buildSectionDropdown(List<PurlinSection> sections, {double? width}) {
    final currentValue = widget.row.inputs[PurlinRow.section] ?? '';

    return SizedBox(
      width: width,
      child: Autocomplete<String>(
        initialValue: TextEditingValue(text: currentValue),
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text.isEmpty) {
            return sections.map((s) => s.section);
          }
          final searchLower = textEditingValue.text.toLowerCase();
          return sections
              .where((s) => s.section.toLowerCase().contains(searchLower))
              .map((s) => s.section);
        },
        onSelected: (String selection) {
          _updateInput(PurlinRow.section, selection);
        },
        fieldViewBuilder: (context, controller, focusNode, onSubmit) {
          if (controller.text != currentValue && currentValue.isNotEmpty) {
            controller.text = currentValue;
          }

          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: 'Section',
              labelStyle: TextStyle(fontSize: 11),
              suffixIcon: Icon(Icons.search, size: 18),
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: Colors.black, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: Colors.black, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: Colors.black, width: 2),
              ),
              isDense: true,
            ),
            style: TextStyle(fontSize: 13),
            onChanged: (value) {
              _updateInput(PurlinRow.section, value);
            },
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(4),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: 200,
                  maxWidth: width ?? 300,
                ),
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final option = options.elementAt(index);
                    return InkWell(
                      onTap: () => onSelected(option),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(option, style: TextStyle(fontSize: 13)),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalculatedTable(CalculatedPurlinRow calculated) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final columns = [
      ('KG/M', calculated.kgPerM?.toStringAsFixed(2) ?? '—'),
      ('Qty', calculated.qty?.toString() ?? '—'),
      ('Total LM', calculated.totalLM?.toStringAsFixed(3) ?? '—'),
      (r'$/M', calculated.dollarPerM?.toStringAsFixed(2) ?? '—'),
      ('Wt. (Kgs)', calculated.weightKg?.toStringAsFixed(1) ?? '—'),
      (
        'Supply Cost',
        calculated.supplyCost != null
            ? '\$${calculated.supplyCost!.toStringAsFixed(0)}'
            : '—',
      ),
      (
        'Install',
        calculated.installRate != null
            ? '\$${calculated.installRate!.toStringAsFixed(2)}'
            : '\$10.00',
      ),
      (
        'Total',
        calculated.totalCost != null
            ? '\$${calculated.totalCost!.toStringAsFixed(0)}'
            : '—',
      ),
    ];

    double columnWidth(String label) => switch (label) {
      'Supply Cost' => 128,
      'Install' => 96,
      'Total' => 108,
      _ => 96,
    };

    return Container(
      margin: EdgeInsets.only(left: 60, right: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 50,
            dataRowMinHeight: 40,
            dataRowMaxHeight: 40,
            horizontalMargin: 8,
            columnSpacing: 10,
            headingRowColor: WidgetStateProperty.all(AppColors.primaryBlue),
            dataRowColor: WidgetStateProperty.all(
              isDark ? const Color(0xFF1e3a52) : const Color(0xFFF0F8FF),
            ),
            border: TableBorder.all(color: Colors.black, width: 2),
            columns: columns.map((col) {
              return DataColumn(
                label: SizedBox(
                  width: columnWidth(col.$1),
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      col.$1,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              );
            }).toList(),
            rows: [
              DataRow(
                cells: columns.map((col) {
                  return DataCell(
                    SafeTooltip(
                      message: col.$2,
                      waitDuration: const Duration(milliseconds: 500),
                      child: SizedBox(
                        width: columnWidth(col.$1),
                        child: Center(
                          child: Container(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              col.$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
