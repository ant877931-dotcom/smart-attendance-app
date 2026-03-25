class ValidationUtils {
  /// Validator for non-empty fields.
  static String? notEmpty(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }

  /// Validator for email format.
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required.';
    }
    final emailRegex = RegExp(
        r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+");
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Validator for password complexity.
  /// Requires at least 6 characters.
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters long.';
    }
    // TODO: Add more complexity rules if needed (e.g., uppercase, numbers, symbols)
    return null;
  }

  /// Validator for numeric fields.
  static String? number(String? value, {String fieldName = 'This field'}) {
     if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    if (int.tryParse(value.trim()) == null) {
      return '$fieldName must be a valid number.';
    }
    return null;
  }
}
