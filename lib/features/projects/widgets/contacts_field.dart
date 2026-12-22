import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../utils/contacts_validator.dart';

/// Multi-line contacts field with validation and chip display
class ContactsField extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onTouched;
  final bool showError;

  const ContactsField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onTouched,
    this.showError = false,
  });

  @override
  State<ContactsField> createState() => _ContactsFieldState();
}

class _ContactsFieldState extends State<ContactsField> {
  final TextEditingController _controller = TextEditingController();
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.value;
  }

  @override
  void didUpdateWidget(ContactsField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
      _validate();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _validate() {
    setState(() {
      _validationError = ContactsValidator.validate(_controller.text);
    });
  }

  void _onChanged(String text) {
    widget.onChanged(text);
    _validate();
  }

  List<String> get _parsedContacts {
    return ContactsValidator.parseContacts(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final contacts = _parsedContacts;
    final hasError =
        widget.showError && (_validationError != null || contacts.isEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          maxLines: 4,
          decoration: InputDecoration(
            hintText:
                'Enter emails and/or Australian phone numbers\nSeparated by comma, semicolon, or new line',
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? AppColors.danger : AppColors.inputBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? AppColors.danger : AppColors.inputBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? AppColors.danger : AppColors.focusBorder,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.all(12),
          ),
          style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
          onChanged: _onChanged,
          onTap: widget.onTouched,
        ),

        // Display parsed contacts as chips
        if (contacts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: contacts.map((contact) {
                final isEmail = ContactsValidator.isValidEmail(contact);
                final isPhone = ContactsValidator.isValidAusPhone(contact);
                final isValid = isEmail || isPhone;

                return Container(
                  decoration: BoxDecoration(
                    color: isValid
                        ? AppColors.success.withValues(alpha: 0.1)
                        : AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isValid
                          ? AppColors.success.withValues(alpha: 0.3)
                          : AppColors.danger.withValues(alpha: 0.3),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isEmail
                            ? Icons.email_outlined
                            : isPhone
                            ? Icons.phone_outlined
                            : Icons.error_outline,
                        size: 14,
                        color: isValid ? AppColors.success : AppColors.danger,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        contact,
                        style: TextStyle(
                          fontSize: 13,
                          color: isValid ? AppColors.success : AppColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),

        // Error message
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _validationError ?? 'Required',
              style: TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ),

        // Helper text
        if (!hasError && contacts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Accepts both emails and Australian phone numbers (e.g., 0412 345 678 or +61 2 1234 5678)',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
      ],
    );
  }
}
