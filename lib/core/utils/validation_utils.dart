import 'package:flutter/material.dart';

/// ============================================================
/// Validation Utils - Input validation helpers
/// ============================================================

class ValidationUtils {
  ValidationUtils._();

  /// Validate email format
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email tidak boleh kosong';
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value)) {
      return 'Format email tidak valid';
    }

    return null;
  }

  /// Check if email is valid (returns boolean)
  static bool isValidEmail(String? value) {
    return validateEmail(value) == null;
  }

  /// Validate password strength
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password tidak boleh kosong';
    }

    if (value.length < 6) {
      return 'Password minimal 6 karakter';
    }

    return null;
  }

  /// Check if password is valid (returns boolean)
  /// Password must have: uppercase, lowercase, number, special char, min 8 chars
  static bool isValidPassword(String? value) {
    if (value == null || value.isEmpty) return false;
    if (value.length < 8) return false;
    if (!hasUppercaseLetters(value)) return false;
    if (!hasLowercaseLetters(value)) return false;
    if (!hasNumbers(value)) return false;
    if (!hasSpecialCharacters(value)) return false;
    return true;
  }

  /// Validate password match
  static String? validatePasswordMatch(String? value, String? matchValue) {
    if (value != matchValue) {
      return 'Password tidak cocok';
    }
    return null;
  }

  /// Validate required field
  static String? validateRequired(String? value, [String fieldName = 'Field']) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName tidak boleh kosong';
    }
    return null;
  }

  /// Validate minimum length
  static String? validateMinLength(
    String? value,
    int minLength, [
    String fieldName = 'Field',
  ]) {
    if (value == null || value.length < minLength) {
      return '$fieldName minimal $minLength karakter';
    }
    return null;
  }

  /// Validate maximum length
  static String? validateMaxLength(
    String? value,
    int maxLength, [
    String fieldName = 'Field',
  ]) {
    if (value != null && value.length > maxLength) {
      return '$fieldName maksimal $maxLength karakter';
    }
    return null;
  }

  /// Validate phone number (Indonesian format)
  static String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Nomor HP tidak boleh kosong';
    }

    // Remove all non-digit characters
    final cleanPhone = value.replaceAll(RegExp(r'\D'), '');

    if (cleanPhone.length < 10 || cleanPhone.length > 15) {
      return 'Nomor HP tidak valid';
    }

    return null;
  }

  /// Check if phone number is valid (returns boolean)
  static bool isValidPhoneNumber(String? value) {
    return validatePhone(value) == null;
  }

  /// Validate name (letters and spaces only)
  static String? validateName(String? value, [String fieldName = 'Nama']) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName tidak boleh kosong';
    }

    if (value.length < 2) {
      return '$fieldName minimal 2 karakter';
    }

    // Allow letters, spaces, dots, and apostrophes for names like "John's"
    final nameRegex = RegExp(r"^[a-zA-Z\s\.']+$");
    if (!nameRegex.hasMatch(value)) {
      return '$fieldName hanya boleh huruf';
    }

    return null;
  }

  /// Check if name is valid (returns boolean)
  /// Allows letters, spaces, dots, apostrophes, hyphens, min 2, max 50 chars
  static bool isValidName(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    if (value.length < 2 || value.length > 50) return false;
    final nameRegex = RegExp(r"^[a-zA-Z\s\.']+$");
    // Also allow hyphens for names like "Mary-Jane"
    final extendedNameRegex = RegExp(r"^[a-zA-Z\s\.\'-]+$");
    return nameRegex.hasMatch(value) || extendedNameRegex.hasMatch(value);
  }

  /// Validate age
  static String? validateAge(String? value) {
    if (value == null || value.isEmpty) {
      return 'Umur tidak boleh kosong';
    }

    final age = int.tryParse(value);
    if (age == null) {
      return 'Umur harus angka';
    }

    if (age < 17) {
      return 'Minimal 17 tahun';
    }

    if (age > 100) {
      return 'Umur tidak valid';
    }

    return null;
  }

  /// Validate dropdown selection
  static String? validateDropdown(
    String? value, [
    String fieldName = 'Pilihan',
  ]) {
    if (value == null || value.isEmpty) {
      return 'Silakan pilih $fieldName';
    }
    return null;
  }

  /// Validate URL
  static String? validateUrl(String? value) {
    if (value == null || value.isEmpty) {
      return null; // URL is optional
    }

    final urlRegex = RegExp(
      r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$',
    );

    if (!urlRegex.hasMatch(value)) {
      return 'Format URL tidak valid';
    }

    return null;
  }

  /// Check if URL is valid (returns boolean)
  static bool isValidUrl(String? value) {
    return validateUrl(value) == null;
  }

  /// Check if NIP is valid (Indonesian employee ID)
  /// Must be 12-16 digits
  static bool isValidNIP(String? value) {
    if (value == null || value.isEmpty) return false;
    final nipRegex = RegExp(r'^\d{12,16}$');
    return nipRegex.hasMatch(value);
  }

  /// Check if organization name is valid
  static bool isValidOrganizationName(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    if (value.length > 100) return false;
    // Allow letters, numbers, spaces, dots, commas, dashes - but must have at least one letter
    final orgRegex = RegExp(r'^[a-zA-Z][a-zA-Z0-9\s\.\,\-]*$');
    return orgRegex.hasMatch(value);
  }

  /// Check if organization code is valid (3-50 chars, alphanumeric with _-.)
  static bool isValidOrganizationCode(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    if (value.length < 3 || value.length > 50) return false;
    final codeRegex = RegExp(r'^[a-zA-Z0-9_\-\.]+$');
    return codeRegex.hasMatch(value);
  }

  /// Check if location name is valid
  static bool isValidLocationName(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    if (value.length > 100) return false;
    // Allow letters, numbers, spaces
    final locRegex = RegExp(r'^[a-zA-Z0-9\s]+$');
    return locRegex.hasMatch(value);
  }

  /// Check if latitude is valid (-90 to 90)
  static bool isValidLatitude(double? value) {
    if (value == null) return false;
    return value >= -90.0 && value <= 90.0 && !value.isNaN && !value.isInfinite;
  }

  /// Check if longitude is valid (-180 to 180)
  static bool isValidLongitude(double? value) {
    if (value == null) return false;
    return value >= -180.0 &&
        value <= 180.0 &&
        !value.isNaN &&
        !value.isInfinite;
  }

  /// Check if radius is valid (> 0)
  static bool isValidRadius(double? value) {
    if (value == null) return false;
    return value > 0 && !value.isNaN && !value.isInfinite;
  }

  /// Check if date range is valid (start <= end)
  static bool isValidDateRange(DateTime? startDate, DateTime? endDate) {
    if (startDate == null || endDate == null) return false;
    return startDate.isBefore(endDate) || startDate.isAtSameMomentAs(endDate);
  }

  /// Check if time range is valid (start <= end)
  static bool isValidTimeRange(TimeOfDay? startTime, TimeOfDay? endTime) {
    if (startTime == null || endTime == null) return false;
    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;
    return startMinutes <= endMinutes;
  }

  /// Check if date is valid
  static bool isValidDate(DateTime? date) {
    if (date == null) return false;
    // Check if year, month, day are within valid ranges
    return date.year > 0 &&
        date.month >= 1 &&
        date.month <= 12 &&
        date.day >= 1 &&
        date.day <= 31;
  }

  /// Check if time is valid
  static bool isValidTime(TimeOfDay? time) {
    if (time == null) return false;
    return time.hour >= 0 &&
        time.hour <= 23 &&
        time.minute >= 0 &&
        time.minute <= 59;
  }

  /// Check if string contains only numeric characters (with optional decimal/negative)
  static bool isValidNumericString(String? value) {
    if (value == null || value.isEmpty) return false;
    final numericRegex = RegExp(r'^-?\d+(\.\d+)?$');
    return numericRegex.hasMatch(value);
  }

  /// Check if string contains only alphanumeric characters
  static bool isValidAlphanumericString(String? value) {
    if (value == null || value.isEmpty) return false;
    final alphaNumericRegex = RegExp(r'^[a-zA-Z0-9]+$');
    return alphaNumericRegex.hasMatch(value);
  }

  /// Check if string contains special characters
  static bool hasSpecialCharacters(String? value) {
    if (value == null || value.isEmpty) return false;
    final specialCharRegex = RegExp(
      r'[!@#$%^&*()_+\-=\[\]{};:' + r'"' + r'\\|,.<>\/?]',
    );
    return specialCharRegex.hasMatch(value);
  }

  /// Check if string contains uppercase letters
  static bool hasUppercaseLetters(String? value) {
    if (value == null || value.isEmpty) return false;
    final upperRegex = RegExp(r'[A-Z]');
    return upperRegex.hasMatch(value);
  }

  /// Check if string contains lowercase letters
  static bool hasLowercaseLetters(String? value) {
    if (value == null || value.isEmpty) return false;
    final lowerRegex = RegExp(r'[a-z]');
    return lowerRegex.hasMatch(value);
  }

  /// Check if string contains numbers
  static bool hasNumbers(String? value) {
    if (value == null || value.isEmpty) return false;
    final numberRegex = RegExp(r'[0-9]');
    return numberRegex.hasMatch(value);
  }

  /// Check if string length is within range
  static bool isValidLength(String? value, int minLength, int maxLength) {
    if (value == null) return false;
    return value.length >= minLength && value.length <= maxLength;
  }

  /// Check if string is not empty (not null, not empty, not just whitespace)
  static bool isNotEmpty(String? value) {
    if (value == null) return false;
    return value.trim().isNotEmpty;
  }

  /// Check if string contains whitespace
  static bool hasWhitespace(String? value) {
    if (value == null || value.isEmpty) return false;
    return value.contains(RegExp(r'\s'));
  }

  /// Check if IP address is valid
  static bool isValidIpAddress(String? value) {
    if (value == null || value.isEmpty) return false;
    final ipRegex = RegExp(r'^((25[0-5]|(2[0-4]|1\d|[1-9]|)\d)\.?\b){4}$');
    return ipRegex.hasMatch(value);
  }

  /// Check if MAC address is valid
  static bool isValidMacAddress(String? value) {
    if (value == null || value.isEmpty) return false;
    final macRegex = RegExp(
      r'^([0-9A-Fa-f]{2}[:-]){5}([0-9A-Fa-f]{2})$|^([0-9A-Fa-f]{4}\.){2}([0-9A-Fa-f]{4})$',
    );
    return macRegex.hasMatch(value);
  }

  /// Check if credit card number is valid (Luhn algorithm)
  static bool isValidCreditCard(String? value) {
    if (value == null || value.isEmpty) return false;
    // Remove spaces and dashes
    final cleanCard = value.replaceAll(RegExp(r'[\s-]'), '');
    if (!RegExp(r'^\d+$').hasMatch(cleanCard)) return false;
    if (cleanCard.length < 13 || cleanCard.length > 19) return false;

    // Luhn algorithm
    int sum = 0;
    bool alternate = false;
    for (int i = cleanCard.length - 1; i >= 0; i--) {
      int n = int.parse(cleanCard[i]);
      if (alternate) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alternate = !alternate;
    }
    return sum % 10 == 0;
  }

  /// Check if postal code is valid
  static bool isValidPostalCode(String? value) {
    if (value == null || value.isEmpty) return false;
    final postalRegex = RegExp(r'^\d{5}(-\d{4})?$');
    return postalRegex.hasMatch(value);
  }

  /// Check if social security number is valid
  static bool isValidSocialSecurityNumber(String? value) {
    if (value == null || value.isEmpty) return false;
    final ssnRegex = RegExp(r'^\d{3}-?\d{2}-?\d{4}$|^\d{9}$');
    return ssnRegex.hasMatch(value);
  }

  /// Check if ISBN is valid
  static bool isValidIsbn(String? value) {
    if (value == null || value.isEmpty) return false;
    final cleanIsbn = value.replaceAll(RegExp(r'[-\s]'), '');

    if (cleanIsbn.length == 10) {
      return _isValidIsbn10(cleanIsbn);
    } else if (cleanIsbn.length == 13) {
      return _isValidIsbn13(cleanIsbn);
    }
    return false;
  }

  static bool _isValidIsbn10(String isbn) {
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += int.parse(isbn[i]) * (10 - i);
    }
    final checkDigit = isbn[9].toUpperCase();
    final lastNum = checkDigit == 'X' ? 10 : int.tryParse(checkDigit);
    if (lastNum == null) return false;
    sum += lastNum;
    return sum % 11 == 0;
  }

  static bool _isValidIsbn13(String isbn) {
    int sum = 0;
    for (int i = 0; i < 12; i++) {
      sum += int.parse(isbn[i]) * (i.isEven ? 1 : 3);
    }
    final checkDigit = int.parse(isbn[12]);
    final calculatedCheck = (10 - (sum % 10)) % 10;
    return checkDigit == calculatedCheck;
  }

  /// Check if UUID is valid
  static bool isValidUuid(String? value) {
    if (value == null || value.isEmpty) return false;
    final uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$|^[0-9a-fA-F]{32}$',
    );
    return uuidRegex.hasMatch(value);
  }

  /// Check if hex color is valid (#RGB or #RRGGBB)
  static bool isValidHexColor(String? value) {
    if (value == null || value.isEmpty) return false;
    final hexRegex = RegExp(r'^#?([0-9A-Fa-f]{3}|[0-9A-Fa-f]{6})$');
    return hexRegex.hasMatch(value);
  }

  /// Check if RGB color is valid
  static bool isValidRgbColor(String? value) {
    if (value == null || value.isEmpty) return false;
    final rgbRegex = RegExp(
      r'^rgb\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*\)$',
    );
    final match = rgbRegex.firstMatch(value);
    if (match == null) return false;
    final r = int.parse(match.group(1)!);
    final g = int.parse(match.group(2)!);
    final b = int.parse(match.group(3)!);
    return r >= 0 && r <= 255 && g >= 0 && g <= 255 && b >= 0 && b <= 255;
  }

  /// Check if HSL color is valid
  static bool isValidHslColor(String? value) {
    if (value == null || value.isEmpty) return false;
    final hslRegex = RegExp(
      r'^hsl\(\s*(\d{1,3})\s*,\s*(\d{1,3})%\s*,\s*(\d{1,3})%\s*\)$',
    );
    final match = hslRegex.firstMatch(value);
    if (match == null) return false;
    final h = int.parse(match.group(1)!);
    final s = int.parse(match.group(2)!);
    final l = int.parse(match.group(3)!);
    return h >= 0 && h <= 360 && s >= 0 && s <= 100 && l >= 0 && l <= 100;
  }

  /// Check if file extension is valid
  static bool isValidFileExtension(
    String? fileName,
    List<String> allowedExtensions,
  ) {
    if (fileName == null || fileName.isEmpty || allowedExtensions.isEmpty)
      return false;
    final ext = fileName.split('.').last.toLowerCase();
    return allowedExtensions.map((e) => e.toLowerCase()).contains(ext);
  }

  /// Check if file size is valid (between min and max)
  static bool isValidFileSize(int fileSize, int minSize, int maxSize) {
    return fileSize >= minSize && fileSize <= maxSize;
  }

  /// Check if file name is valid
  static bool isValidFileName(String? value) {
    if (value == null || value.isEmpty) return false;
    final fileNameRegex = RegExp(r'^[a-zA-Z0-9_\-\.]+$');
    return fileNameRegex.hasMatch(value);
  }

  /// Check if directory path is valid
  static bool isValidDirectoryPath(String? value) {
    if (value == null || value.isEmpty) return false;
    // Unix-like or Windows path - must not end with file extension pattern
    final dirRegex = RegExp(r'^(\/[\w\.\-]+)*\/?$|^[a-zA-Z]:\\[\w\.\-]+\\$');
    return dirRegex.hasMatch(value);
  }

  /// Check if file path is valid
  static bool isValidFilePath(String? value) {
    if (value == null || value.isEmpty) return false;
    // Unix-like or Windows path with file name
    final fileRegex = RegExp(
      r'^(\/[\w\.\-]+)+\/[\w\.\-]+$|^[a-zA-Z]:\\[\w\.\-]+\\[\\[\w\.\-]+$',
    );
    return fileRegex.hasMatch(value);
  }

  /// Check if query parameters are valid (no empty keys or values)
  static bool isValidQueryParameters(Map<String, String>? params) {
    if (params == null) return true;
    for (final entry in params.entries) {
      if (entry.key.isEmpty || entry.value.isEmpty) return false;
    }
    return true;
  }

  /// Check if headers are valid (no empty keys or values)
  static bool isValidHeaders(Map<String, String>? headers) {
    if (headers == null) return true;
    for (final entry in headers.entries) {
      if (entry.key.isEmpty || entry.value.isEmpty) return false;
    }
    return true;
  }

  /// Check if body is valid (no empty keys or values)
  static bool isValidBody(Map<String, dynamic>? body) {
    if (body == null) return true;
    for (final entry in body.entries) {
      if (entry.key.isEmpty) return false;
      if (entry.value == null || entry.value.toString().isEmpty) return false;
    }
    return true;
  }

  /// Check if HTTP request is valid
  static bool isValidRequest(
    String method,
    String url,
    Map<String, String>? headers,
    Map<String, dynamic>? body,
  ) {
    if (method.isEmpty || url.isEmpty) return false;
    if (!isValidHeaders(headers)) return false;
    if (!isValidBody(body)) return false;
    return true;
  }

  /// Check if HTTP response is valid (status code 200-599)
  static bool isValidResponse(
    int statusCode,
    Map<String, String>? headers,
    Map<String, dynamic>? body,
  ) {
    if (statusCode < 200 || statusCode > 599) return false;
    if (!isValidHeaders(headers)) return false;
    if (!isValidBody(body)) return false;
    return true;
  }

  /// Check if API endpoint is valid
  static bool isValidApiEndpoint(String? url) {
    if (url == null || url.isEmpty) return false;
    final endpointRegex = RegExp(
      r'^https?:\/\/[a-zA-Z0-9\-\.]+(\/[a-zA-Z0-9\-\._\?&=\/]*)*$',
    );
    return endpointRegex.hasMatch(url);
  }

  /// Check if API method is valid
  static bool isValidApiMethod(String? method) {
    if (method == null || method.isEmpty) return false;
    final validMethods = [
      'GET',
      'POST',
      'PUT',
      'DELETE',
      'PATCH',
      'HEAD',
      'OPTIONS',
      'TRACE',
      'CONNECT',
    ];
    return validMethods.contains(method.toUpperCase());
  }

  /// Check if API version is valid (e.g., v1, v2, v1.0)
  static bool isValidApiVersion(String? version) {
    if (version == null || version.isEmpty) return false;
    final versionRegex = RegExp(r'^v\d+(\.\d+)*$');
    return versionRegex.hasMatch(version);
  }

  /// Combine multiple validators
  static String? combine(List<String? Function()> validators) {
    for (final validator in validators) {
      final error = validator();
      if (error != null) {
        return error;
      }
    }
    return null;
  }
}

/// ============================================================
/// Form Helpers - Common form validation patterns
/// ============================================================
class FormHelpers {
  FormHelpers._();

  /// Common validators for registration form
  static Map<String, String? Function()> getRegistrationValidators({
    required String email,
    required String password,
    required String confirmPassword,
    required String fullName,
    required String? selectedJK,
    required String? selectedPendidikan,
    required String? selectedStatus,
    required String? selectedUmur,
  }) {
    return {
      'email': () => ValidationUtils.validateEmail(email),
      'password': () => ValidationUtils.validatePassword(password),
      'confirmPassword': () =>
          ValidationUtils.validatePasswordMatch(confirmPassword, password),
      'fullName': () => ValidationUtils.validateName(fullName, 'Nama Lengkap'),
      'jenisKelamin': () =>
          ValidationUtils.validateDropdown(selectedJK, 'Jenis Kelamin'),
      'pendidikan': () =>
          ValidationUtils.validateDropdown(selectedPendidikan, 'Pendidikan'),
      'status': () =>
          ValidationUtils.validateDropdown(selectedStatus, 'Status Pernikahan'),
      'umur': () => ValidationUtils.validateAge(selectedUmur),
    };
  }

  /// Common validators for login form
  static Map<String, String? Function()> getLoginValidators({
    required String email,
    required String password,
  }) {
    return {
      'email': () => ValidationUtils.validateEmail(email),
      'password': () => ValidationUtils.validatePassword(password),
    };
  }

  /// Common validators for profile update
  static Map<String, String? Function()> getProfileValidators({
    required String fullName,
    required String? selectedJK,
    required String? selectedPendidikan,
    required String? selectedStatus,
    required String? selectedUmur,
  }) {
    return {
      'fullName': () => ValidationUtils.validateName(fullName, 'Nama Lengkap'),
      'jenisKelamin': () =>
          ValidationUtils.validateDropdown(selectedJK, 'Jenis Kelamin'),
      'pendidikan': () =>
          ValidationUtils.validateDropdown(selectedPendidikan, 'Pendidikan'),
      'status': () =>
          ValidationUtils.validateDropdown(selectedStatus, 'Status Pernikahan'),
      'umur': () => ValidationUtils.validateAge(selectedUmur),
    };
  }
}
