/// Validator for contacts field (emails and Australian phone numbers)
class ContactsValidator {
  static final _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static final _ausPhoneRegex = RegExp(
    r'^(?:\+?61|0)[2-478](?:[ -]?[0-9]){8}$',
  );

  /// Parse contacts from text (comma/semicolon/newline separated)
  static List<String> parseContacts(String text) {
    if (text.trim().isEmpty) return [];

    return text
        .split(RegExp(r'[,;\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Check if string is valid email
  static bool isValidEmail(String contact) {
    return _emailRegex.hasMatch(contact);
  }

  /// Check if string is valid Australian phone
  static bool isValidAusPhone(String contact) {
    final cleaned = contact.replaceAll(RegExp(r'[\s-]'), '');
    return _ausPhoneRegex.hasMatch(cleaned);
  }

  /// Validate contacts list
  /// Returns error message or null if valid
  static String? validate(String text) {
    final contacts = parseContacts(text);

    if (contacts.isEmpty) {
      return 'At least one email or phone number is required';
    }

    bool hasValidContact = false;
    for (final contact in contacts) {
      if (isValidEmail(contact) || isValidAusPhone(contact)) {
        hasValidContact = true;
      } else {
        return 'Invalid contact: $contact (must be valid email or Australian phone)';
      }
    }

    if (!hasValidContact) {
      return 'At least one valid email or phone number is required';
    }

    return null;
  }
}
