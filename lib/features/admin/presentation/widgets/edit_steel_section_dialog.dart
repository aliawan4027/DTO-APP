import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/steel/steel_section.dart';

class EditSteelSectionDialog extends StatefulWidget {
  final SteelSection section;
  final Function(SteelSection) onSave;

  const EditSteelSectionDialog({
    super.key,
    required this.section,
    required this.onSave,
  });

  @override
  State<EditSteelSectionDialog> createState() => _EditSteelSectionDialogState();
}

class _EditSteelSectionDialogState extends State<EditSteelSectionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _kgPerMController;
  late final TextEditingController _areaPerMController;
  late final TextEditingController _ratePerTonneController;

  @override
  void initState() {
    super.initState();
    _kgPerMController = TextEditingController(
      text: widget.section.kgPerM.toString(),
    );
    _areaPerMController = TextEditingController(
      text: widget.section.areaPerM.toString(),
    );
    _ratePerTonneController = TextEditingController(
      text: widget.section.ratePerTonne.toString(),
    );
  }

  @override
  void dispose() {
    _kgPerMController.dispose();
    _areaPerMController.dispose();
    _ratePerTonneController.dispose();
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
                    Icon(Icons.edit, color: AppColors.primaryBlue, size: 28),
                    const SizedBox(width: AppTheme.spacing12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Edit Steel Section', style: AppTheme.heading3),
                          const SizedBox(height: 4),
                          Text(
                            widget.section.designation,
                            style: AppTheme.bodyLarge.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacing8),
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacing12),
                  decoration: BoxDecoration(
                    color: AppColors.textMuted.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: AppTheme.spacing8),
                      Expanded(
                        child: Text(
                          'Material Type: ${widget.section.matType}',
                          style: AppTheme.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTheme.spacing24),

                // Form fields in a grid layout
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _kgPerMController,
                        decoration: const InputDecoration(
                          labelText: 'Mass (kg/m)',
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
                          labelText: 'Surface Area (m²/m)',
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
                    labelText: 'Rate Per Tonne (\$)',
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

                // Warning message
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacing12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: AppTheme.spacing8),
                      Expanded(
                        child: Text(
                          'Changes will affect all steel tonnage calculations using this section.',
                          style: AppTheme.caption.copyWith(
                            color: Colors.orange.shade900,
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
                      icon: const Icon(Icons.save, size: 18),
                      label: const Text('Save Changes'),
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
      final updatedSection = widget.section.copyWith(
        kgPerM: double.parse(_kgPerMController.text),
        areaPerM: double.parse(_areaPerMController.text),
        ratePerTonne: double.parse(_ratePerTonneController.text),
      );
      widget.onSave(updatedSection);
    }
  }
}
