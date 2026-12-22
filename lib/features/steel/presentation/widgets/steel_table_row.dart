import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/steel_providers.dart';
import '../../../../core/utils/fraction_parser.dart';
import '../../../../core/utils/number_formatter.dart';
import '../../../../domain/steel/steel_row.dart';
import '../../../../domain/steel/steel_section.dart';
import '../../../../domain/steel/steel_calculator.dart';
import '../../../../domain/steel/calculated_row.dart';

/// New table-based row matching Excel sheet design with keyboard shortcuts
class SteelTableRow extends ConsumerStatefulWidget {
  final SteelRow row;
  final int index;
  final String projectKey;
  final Function(SteelRow) onUpdate;
  final VoidCallback onDelete;
  final VoidCallback? onCopyRowDown;
  final VoidCallback? onSaveAllRows;
  final VoidCallback? onCycleBuildingUp;
  final VoidCallback? onFocusNextRow;
  final Map<String, double>? projectRates;

  const SteelTableRow({
    super.key,
    required this.row,
    required this.index,
    required this.projectKey,
    required this.onUpdate,
    required this.onDelete,
    this.onCopyRowDown,
    this.onCycleBuildingUp,
    this.onSaveAllRows,
    this.onFocusNextRow,
    this.projectRates,
  });

  @override
  ConsumerState<SteelTableRow> createState() => _SteelTableRowState();
}

class _SteelTableRowState extends ConsumerState<SteelTableRow> {
  late Map<String, TextEditingController> _controllers;
  late Map<String, FocusNode> _focusNodes;
  late List<String> _fieldOrder;

  @override
  void initState() {
    super.initState();
    _fieldOrder = [
      SteelRow.memberId,
      SteelRow.drgNo,
      SteelRow.steelSection,
      SteelRow.treatment,
      SteelRow.qty,
      SteelRow.unitLength,
      SteelRow.comments,
    ];
    _initControllers();
    _initFocusNodes();
  }

  void _initControllers() {
    _controllers = {
      SteelRow.memberId: TextEditingController(
        text: widget.row.inputs[SteelRow.memberId] ?? '',
      ),
      SteelRow.drgNo: TextEditingController(
        text: widget.row.inputs[SteelRow.drgNo] ?? '',
      ),
      SteelRow.steelSection: TextEditingController(
        text: widget.row.inputs[SteelRow.steelSection] ?? '',
      ),
      SteelRow.treatment: TextEditingController(
        text: widget.row.inputs[SteelRow.treatment] ?? '',
      ),
      SteelRow.qty: TextEditingController(
        text: widget.row.inputs[SteelRow.qty] ?? '',
      ),
      SteelRow.unitLength: TextEditingController(
        text: widget.row.inputs[SteelRow.unitLength] ?? '',
      ),
      SteelRow.comments: TextEditingController(
        text: widget.row.inputs[SteelRow.comments] ?? '',
      ),
    };
  }

  void _initFocusNodes() {
    _focusNodes = {};
    for (var field in _fieldOrder) {
      // Skip section field - Autocomplete manages its own focus node
      if (field == SteelRow.steelSection) continue;

      final node = FocusNode();

      // Add listener for length field to convert fraction on focus lost
      if (field == SteelRow.unitLength) {
        node.addListener(() {
          if (!mounted) return;
          if (!node.hasFocus) {
            // Focus lost - convert fraction if present
            final value = _controllers[field]!.text;
            if (value.contains('/')) {
              final parsed = FractionParser.parse(value);
              if (parsed != null) {
                final formatted = FractionParser.format(parsed, decimals: 2);
                if (mounted) {
                  _controllers[field]!.text = formatted;
                  _updateInput(field, formatted);
                }
              }
            }
          }
        });
      }

      _focusNodes[field] = node;
    }
  }

  @override
  void dispose() {
    // Dispose all focus nodes first
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    // Then dispose controllers
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event, String currentField) {
    if (event is! KeyDownEvent) return;
    if (!mounted) return; // Don't handle events if disposed

    final currentIndex = _fieldOrder.indexOf(currentField);

    // Right Arrow or Tab → Next field
    if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
        event.logicalKey == LogicalKeyboardKey.tab) {
      if (currentIndex < _fieldOrder.length - 1) {
        final nextField = _fieldOrder[currentIndex + 1];
        if (_focusNodes.containsKey(nextField) && mounted) {
          _focusNodes[nextField]?.requestFocus();
        }
      }
    }
    // Left Arrow → Previous field
    else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (currentIndex > 0) {
        final prevField = _fieldOrder[currentIndex - 1];
        if (_focusNodes.containsKey(prevField) && mounted) {
          _focusNodes[prevField]?.requestFocus();
        }
      }
    }
    // Down Arrow → Copy current row data down
    else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      widget.onCopyRowDown?.call();
      // After copying, focus the new row's Member ID field
      widget.onFocusNextRow?.call();
    }
    // Up Arrow → Cycle building
    else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      widget.onCycleBuildingUp?.call();
    }
    // Enter → Save all rows
    else if (event.logicalKey == LogicalKeyboardKey.enter) {
      widget.onSaveAllRows?.call();
    }
  }

  void _updateInput(String field, String value) {
    // DON'T convert fraction immediately — only on blur
    final updatedInputs = Map<String, String>.from(widget.row.inputs);
    updatedInputs[field] = value;
    widget.onUpdate(widget.row.copyWith(inputs: updatedInputs));
  }

  @override
  Widget build(BuildContext context) {
    final sectionsAsync = ref.watch(steelSectionsProvider);
    final ratesAsync = ref.watch(steelRatesProvider(widget.projectKey));

    return sectionsAsync.when(
      data: (sections) => ratesAsync.when(
        data: (rates) {
          final sectionName = widget.row.inputs[SteelRow.steelSection] ?? '';
          final section = sections.cast<SteelSection?>().firstWhere(
            (s) => s?.designation == sectionName,
            orElse: () => null,
          );

          // Calculate with project-specific rates
          final calculated = SteelCalculator.calculate(
            inputs: widget.row.inputs,
            section: section,
            rates: rates,
            projectRates: widget.projectRates,
          );

          return _buildTableRow(context, sections, calculated);
        },
        loading: () => _buildLoadingRow(),
        error: (e, st) => _buildErrorRow(e),
      ),
      loading: () => _buildLoadingRow(),
      error: (e, st) => _buildErrorRow(e),
    );
  }

  Widget _buildTableRow(
    BuildContext context,
    List<SteelSection> sections,
    CalculatedRow calculated,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          // Input row
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppTheme.spacing12,
              vertical: AppTheme.spacing8,
            ),
            child: Row(
              children: [
                // # Badge
                _buildIndexBadge(),
                SizedBox(width: AppTheme.spacing12),
                // Input fields (Member ID, Drg No, Section, Treatment, Qty, Length, Comments)
                Expanded(child: _buildInputFields(context, sections)),
                // Actions
                _buildActions(context),
              ],
            ),
          ),
          // Calculated values table — ALWAYS shown
          _buildCalculatedTable(context, calculated),
        ],
      ),
    );
  }

  Widget _buildIndexBadge() {
    final buildingLabel = widget.row.buildingLabel ?? '';

    return Container(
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
    );
  }

  Widget _buildInputFields(BuildContext context, List<SteelSection> sections) {
    return Wrap(
      spacing: AppTheme.spacing8,
      runSpacing: AppTheme.spacing8,
      children: [
        _buildTextField('Member ID', SteelRow.memberId, width: 120),
        _buildTextField('Drg No', SteelRow.drgNo, width: 100),
        _buildSectionDropdown(sections, width: 150),
        _buildTreatmentDropdown(width: 100),
        _buildTextField('Qty', SteelRow.qty, width: 80, isNumber: true),
        _buildTextField(
          'Length (m)',
          SteelRow.unitLength,
          width: 100,
          isNumber: true,
        ),
        _buildTextField('Comments', SteelRow.comments, width: 200),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    String field, {
    double? width,
    bool isNumber = false,
  }) {
    // Member ID and Drg No can contain letters
    final canContainLetters =
        field == SteelRow.memberId || field == SteelRow.drgNo;
    // Length can accept fractions
    final acceptsFraction = field == SteelRow.unitLength;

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
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppTheme.spacing8,
              vertical: AppTheme.spacing8,
            ),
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
          keyboardType: (canContainLetters || field == SteelRow.comments)
              ? TextInputType.text
              : const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: (canContainLetters || field == SteelRow.comments)
              ? null
              : acceptsFraction
              ? [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9./]')),
                ] // Allow digits, dot, slash
              : [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          onChanged: (value) => _updateInput(field, value),
          onTap: () {
            // When tapping into a field, convert fraction in length field if present
            if (acceptsFraction &&
                mounted &&
                _controllers[field]!.text.contains('/')) {
              final value = _controllers[field]!.text;
              final parsed = FractionParser.parse(value);
              if (parsed != null) {
                final formatted = FractionParser.format(parsed, decimals: 2);
                _controllers[field]!.text = formatted;
                _updateInput(field, formatted);
              }
            }
          },
          onEditingComplete: () {
            // On blur/complete for length field, convert fraction if present
            if (acceptsFraction && mounted) {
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
            // Move to next field
            final currentIndex = _fieldOrder.indexOf(field);
            if (currentIndex < _fieldOrder.length - 1 && mounted) {
              final nextField = _fieldOrder[currentIndex + 1];
              if (_focusNodes.containsKey(nextField)) {
                _focusNodes[nextField]?.requestFocus();
              }
            }
          },
        ),
      ),
    );
  }

  Widget _buildSectionDropdown(List<SteelSection> sections, {double? width}) {
    final currentValue = widget.row.inputs[SteelRow.steelSection] ?? '';

    return SizedBox(
      width: width,
      child: Autocomplete<String>(
        initialValue: TextEditingValue(text: currentValue),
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
          _updateInput(SteelRow.steelSection, selection);
          // Move to next field after selection
          final currentIndex = _fieldOrder.indexOf(SteelRow.steelSection);
          if (currentIndex < _fieldOrder.length - 1) {
            Future.delayed(Duration(milliseconds: 100), () {
              if (mounted) {
                _focusNodes[_fieldOrder[currentIndex + 1]]?.requestFocus();
              }
            });
          }
        },
        fieldViewBuilder: (context, controller, focusNode, onSubmit) {
          // Let Autocomplete manage its own focus node - don't store it
          // Just sync the text controller
          if (controller.text != currentValue && currentValue.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && controller.text != currentValue) {
                controller.text = currentValue;
              }
            });
          }

          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: 'Section',
              labelStyle: TextStyle(fontSize: 11),
              suffixIcon: Icon(Icons.search, size: 18),
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppTheme.spacing8,
                vertical: AppTheme.spacing8,
              ),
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
              // Update the input as user types
              _updateInput(SteelRow.steelSection, value);
            },
            onFieldSubmitted: (value) {
              // Enter pressed - move to next field
              onSubmit();
              final currentIndex = _fieldOrder.indexOf(SteelRow.steelSection);
              if (currentIndex < _fieldOrder.length - 1 && mounted) {
                _focusNodes[_fieldOrder[currentIndex + 1]]?.requestFocus();
              }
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

  Widget _buildTreatmentDropdown({double? width}) {
    final treatments = [
      ('', 'None'),
      ('1', '1 Coat'),
      ('2', '2 Coat'),
      ('3', '3 Coat'),
      ('g', 'Galv'),
      ('d', 'Double Dip'),
      ('f', 'Fire Rating'),
    ];

    final currentValue = widget.row.inputs[SteelRow.treatment] ?? '';

    return SizedBox(
      width: width,
      child: DropdownButtonFormField<String>(
        value: currentValue.isEmpty ? '' : currentValue,
        focusNode: _focusNodes[SteelRow.treatment],
        decoration: InputDecoration(
          labelText: 'Treatment',
          labelStyle: TextStyle(fontSize: 11),
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppTheme.spacing8,
            vertical: AppTheme.spacing8,
          ),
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
        isExpanded: true,
        style: TextStyle(
          fontSize: 13,
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
        items: treatments.map((t) {
          return DropdownMenuItem(
            value: t.$1,
            child: Text(t.$2, overflow: TextOverflow.ellipsis),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null && mounted) {
            _updateInput(SteelRow.treatment, value);
            // Move to next field after selection
            final currentIndex = _fieldOrder.indexOf(SteelRow.treatment);
            if (currentIndex < _fieldOrder.length - 1) {
              Future.delayed(Duration(milliseconds: 100), () {
                if (mounted) {
                  _focusNodes[_fieldOrder[currentIndex + 1]]?.requestFocus();
                }
              });
            }
          }
        },
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Delete button only
        IconButton(
          onPressed: widget.onDelete,
          icon: Icon(Icons.delete_outline, size: 20),
          color: AppColors.danger,
          tooltip: 'Delete',
        ),
      ],
    );
  }

  Widget _buildCalculatedTable(BuildContext context, CalculatedRow calculated) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Colorful gradient background
    final cellBg = isDark
        ? const Color(0xFF1e3a52)
        : const Color(0xFFF0F8FF); // Light blue tint

    // Define all columns matching Excel sheet with colors
    final columns = [
      (
        'Mat Type',
        _formatValue(calculated.matType),
        const Color(0xFF4CAF50),
      ), // Green
      (
        'λ Length',
        _formatNumber(calculated.sLength, decimals: 3),
        const Color(0xFF2196F3),
      ), // Blue
      (
        'Kg/m',
        _formatNumber(calculated.kgPerM, decimals: 2),
        const Color(0xFF2196F3),
      ),
      (
        'Area/m',
        _formatNumber(calculated.areaPerM, decimals: 3),
        const Color(0xFF2196F3),
      ),
      (
        'Mass(T)',
        _formatNumber(calculated.mass, decimals: 3),
        const Color(0xFFFF9800),
      ), // Orange
      (
        'Surface Area',
        _formatNumber(calculated.surfaceArea, decimals: 2),
        const Color(0xFF9C27B0),
      ), // Purple
      (
        'Mass(T) Incl W',
        _formatNumber(calculated.massIncW, decimals: 3),
        const Color(0xFFFF9800),
      ),
      (
        'Mass(T) (1.15)',
        _formatNumber(calculated.massIncW, decimals: 3),
        const Color(0xFFFF9800),
      ),
      (
        'Install/Cost',
        _formatCurrency(calculated.installCost ?? 0),
        const Color(0xFF4CAF50),
      ), // Green
      (
        'S.AREA/W/CONN',
        _formatNumber(calculated.lm, decimals: 2),
        const Color(0xFF607D8B),
      ), // Grey
      (
        'Material Cost',
        _formatCurrency(calculated.materialCostTotal),
        const Color(0xFFE91E63),
      ), // Pink
      (
        'Rate \$/t',
        _formatCurrency(calculated.boltsCost),
        const Color(0xFF795548),
      ), // Brown
      (
        'Processing',
        _formatCurrency(calculated.processingCost),
        const Color(0xFF00BCD4),
      ), // Cyan
      (
        'Man Hours',
        _formatNumber(calculated.totalHours, decimals: 1),
        const Color(0xFFFF5722),
      ), // Deep Orange
      (
        'Feb/Cost',
        _formatCurrency(calculated.fabricationCost),
        const Color(0xFF3F51B5),
      ), // Indigo
      (
        '1 Coat',
        _formatCurrency(calculated.coat1),
        const Color(0xFF8BC34A),
      ), // Light Green
      ('2 Coat', _formatCurrency(calculated.coat2), const Color(0xFF8BC34A)),
      ('3 Coat', _formatCurrency(calculated.coat3), const Color(0xFF8BC34A)),
      (
        'HDG',
        _formatCurrency(calculated.galv),
        const Color(0xFF009688),
      ), // Teal
      (
        'Indirect',
        _formatCurrency(calculated.indirectCosts),
        const Color(0xFFFF9800),
      ),
      (
        'Delivery Load',
        _formatNumber(calculated.deliveryLoad, decimals: 2),
        const Color(0xFF607D8B),
      ),
      (
        'Cost',
        _formatCurrency(calculated.costTotal),
        const Color(0xFFD32F2F),
      ), // Red
    ];

    return Container(
      margin: EdgeInsets.only(
        left:
            AppTheme.spacing12 +
            60 +
            AppTheme.spacing12, // Align with bigger badge
        right: AppTheme.spacing12,
        bottom: AppTheme.spacing16,
        top: AppTheme.spacing8,
      ),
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
            headingRowHeight: 50, // Taller header for multi-line text
            dataRowMinHeight: 40, // Keep data rows compact
            dataRowMaxHeight: 40,
            horizontalMargin: 8, // Less margin
            columnSpacing: 8, // Less spacing between columns
            headingRowColor: WidgetStateProperty.all(AppColors.primaryBlue),
            dataRowColor: WidgetStateProperty.all(cellBg),
            border: TableBorder.all(color: Colors.black, width: 2),
            columns: columns.map((col) {
              return DataColumn(
                label: SizedBox(
                  width: 70, // Smaller fixed width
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
                    Tooltip(
                      message: col.$2, // Show full value on hover
                      waitDuration: const Duration(milliseconds: 500),
                      child: SizedBox(
                        width: 70, // Smaller fixed width
                        child: Center(
                          // Center align all values
                          child: Container(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              col.$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white
                                    : Colors.black, // Theme-aware color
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

  Widget _buildLoadingRow() {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.all(AppTheme.spacing16),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildErrorRow(Object error) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.all(AppTheme.spacing16),
      child: Text('Error: $error', style: TextStyle(color: AppColors.danger)),
    );
  }

  String _formatValue(dynamic value) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    return value.toString();
  }

  String _formatNumber(dynamic value, {int decimals = 2}) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    return NumberFormatter.fmt(value);
  }

  String _formatCurrency(dynamic value) {
    if (value == null || value == '-' || value == 'CHECK') return '-';
    if (value is! double && value is! int) return '-';
    final num = value is int ? value.toDouble() : value as double;
    return NumberFormatter.currency(num);
  }
}
