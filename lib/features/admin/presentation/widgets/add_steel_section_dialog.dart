import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/steel/steel_section.dart';

class AddSteelSectionDialog extends StatefulWidget {
  final Function(SteelSection) onSave;

  const AddSteelSectionDialog({super.key, required this.onSave});

  @override
  State<AddSteelSectionDialog> createState() => _AddSteelSectionDialogState();
}

class _AddSteelSectionDialogState extends State<AddSteelSectionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _designationController = TextEditingController();
  final _kgPerMController = TextEditingController();
  final _areaPerMController = TextEditingController();
  final _ratePerTonneController = TextEditingController(text: '1836.0');
  final _matTypeController = TextEditingController(text: 'BHP');

  @override
  void dispose() {
    _designationController.dispose();
    _kgPerMController.dispose();
    _areaPerMController.dispose();
    _ratePerTonneController.dispose();
    _matTypeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacing24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.add_circle,
                      color: AppColors.primaryBlue,
                      size: 28,
                    ),
                    const SizedBox(width: AppTheme.spacing12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add New Steel Section',
                            style: AppTheme.heading3,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Create a new steel section entry',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacing24),

                // Designation field
                TextFormField(
                  controller: _designationController,
                  decoration: const InputDecoration(
                    labelText: 'Designation *',
                    hintText: 'e.g. 150 UB 14',
                    prefixIcon: Icon(Icons.label),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Designation is required';
                    }
                    if (value.trim().length < 2) {
                      return 'Designation too short';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing16),

                // Material Type text field
                TextFormField(
                  controller: _matTypeController,
                  decoration: const InputDecoration(
                    labelText: 'Material Type *',
                    hintText: 'e.g. BHP, WB, WC, PL, RHS&Pipe',
                    prefixIcon: Icon(Icons.category),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Material type is required';
                    }
                    if (value.trim().isEmpty) {
                      return 'Material type cannot be empty';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacing16),

                // Form fields in a grid layout
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _kgPerMController,
                        decoration: const InputDecoration(
                          labelText: 'Mass (kg/m) *',
                          hintText: '0.00',
                          prefixIcon: Icon(Icons.balance),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,3}'),
                          ),
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Required';
                          }
                          final number = double.tryParse(value);
                          if (number == null || number <= 0) {
                            return 'Must be > 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacing16),
                    Expanded(
                      child: TextFormField(
                        controller: _areaPerMController,
                        decoration: const InputDecoration(
                          labelText: 'Surface Area (m²/m) *',
                          hintText: '0.000',
                          prefixIcon: Icon(Icons.square_foot),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,4}'),
                          ),
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Required';
                          }
                          final number = double.tryParse(value);
                          if (number == null || number <= 0) {
                            return 'Must be > 0';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacing16),

                TextFormField(
                  controller: _ratePerTonneController,
                  decoration: const InputDecoration(
                    labelText: 'Rate Per Tonne (\$) *',
                    hintText: '0.00',
                    prefixIcon: Icon(Icons.attach_money),
                    suffixText: '\$/t',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Rate per tonne is required';
                    }
                    final number = double.tryParse(value);
                    if (number == null || number <= 0) {
                      return 'Rate must be greater than 0';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: AppTheme.spacing24),

                // Info message
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacing12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(
                      color: AppColors.primaryBlue.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 20,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: AppTheme.spacing8),
                      Expanded(
                        child: Text(
                          'This new section will be available in all steel tonnage calculators.',
                          style: AppTheme.caption.copyWith(
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.spacing24),

                // Action buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: AppTheme.spacing12),
                    ElevatedButton.icon(
                      onPressed: _handleSave,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Section'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleSave() {
    if (_formKey.currentState!.validate()) {
      final newSection = SteelSection(
        designation: _designationController.text.trim().toUpperCase(),
        kgPerM: double.parse(_kgPerMController.text),
        areaPerM: double.parse(_areaPerMController.text),
        matType: _matTypeController.text.trim().toUpperCase(),
        ratePerTonne: double.parse(_ratePerTonneController.text),
      );
      widget.onSave(newSection);
    }
  }
}
