import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/purlin_section_providers.dart';
import '../../../../domain/purlins/purlin_section.dart';

class AddPurlinSectionDialog extends ConsumerStatefulWidget {
  const AddPurlinSectionDialog({super.key});

  @override
  ConsumerState<AddPurlinSectionDialog> createState() =>
      _AddPurlinSectionDialogState();
}

class _AddPurlinSectionDialogState
    extends ConsumerState<AddPurlinSectionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _sectionController = TextEditingController();
  final _descriptController = TextEditingController();
  final _kgmController = TextEditingController();
  final _m2mController = TextEditingController();
  final _lmRateController = TextEditingController();
  final _baseController = TextEditingController();
  final _sortBaseController = TextEditingController();
  final _lmPerTController = TextEditingController();
  final _metrollRatePerTController = TextEditingController();
  final _costPerLmController = TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _sectionController.dispose();
    _descriptController.dispose();
    _kgmController.dispose();
    _m2mController.dispose();
    _lmRateController.dispose();
    _baseController.dispose();
    _sortBaseController.dispose();
    _lmPerTController.dispose();
    _metrollRatePerTController.dispose();
    _costPerLmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 700,
        padding: const EdgeInsets.all(AppTheme.spacing24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primaryBlue,
                    size: 28,
                  ),
                  const SizedBox(width: AppTheme.spacing12),
                  Text('Add Purlin Section', style: AppTheme.heading3),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacing24),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _sectionController,
                              decoration: const InputDecoration(
                                labelText: 'Section *',
                                hintText: 'e.g., 150Z15',
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacing16),
                          Expanded(
                            child: TextFormField(
                              controller: _descriptController,
                              decoration: const InputDecoration(
                                labelText: 'Description *',
                                hintText: 'e.g., 150mm Z-section',
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacing16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _kgmController,
                              decoration: const InputDecoration(
                                labelText: 'KGM *',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Invalid number';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacing16),
                          Expanded(
                            child: TextFormField(
                              controller: _m2mController,
                              decoration: const InputDecoration(
                                labelText: 'M2M *',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Invalid number';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacing16),
                          Expanded(
                            child: TextFormField(
                              controller: _lmRateController,
                              decoration: const InputDecoration(
                                labelText: 'LM Rate *',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Invalid number';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacing16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _baseController,
                              decoration: const InputDecoration(
                                labelText: 'BASE *',
                                hintText: 'e.g., Z',
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacing16),
                          Expanded(
                            child: TextFormField(
                              controller: _sortBaseController,
                              decoration: const InputDecoration(
                                labelText: 'Sort Base *',
                                hintText: 'e.g., Z150',
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacing16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _lmPerTController,
                              decoration: const InputDecoration(
                                labelText: 'LM/T *',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Invalid number';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacing16),
                          Expanded(
                            child: TextFormField(
                              controller: _metrollRatePerTController,
                              decoration: const InputDecoration(
                                labelText: 'Vendor Rate *',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Invalid number';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacing16),
                          Expanded(
                            child: TextFormField(
                              controller: _costPerLmController,
                              decoration: const InputDecoration(
                                labelText: 'Cost per LM *',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                if (double.tryParse(value) == null) {
                                  return 'Invalid number';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacing24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: AppTheme.spacing12),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleSubmit,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Add Section'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final section = PurlinSection(
        id: '',
        section: _sectionController.text.trim(),
        descript: _descriptController.text.trim(),
        kgm: double.parse(_kgmController.text),
        m2m: double.parse(_m2mController.text),
        lmRate: double.parse(_lmRateController.text),
        base: _baseController.text.trim(),
        sortBase: _sortBaseController.text.trim(),
        lmPerT: double.parse(_lmPerTController.text),
        metrollRatePerT: double.parse(_metrollRatePerTController.text),
        costPerLm: double.parse(_costPerLmController.text),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await ref.read(purlinSectionRepositoryProvider).add(section);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added "${section.section}" successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add section: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }
}
