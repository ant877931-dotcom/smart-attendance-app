/// ============================================================
/// PASSWORD POLICY VALIDATOR
///
/// Implements strong password policy:
/// - Minimum 12 characters
/// - Uppercase and lowercase letters
/// - Numbers
/// - Special characters
/// - No common passwords
/// - No sequential characters
/// ============================================================

class PasswordPolicy {
  // Configuration
  static const int minLength = 12;
  static const int maxLength = 128;

  // Requirements
  static const bool requireUppercase = true;
  static const bool requireLowercase = true;
  static const bool requireNumbers = true;
  static const bool requireSpecialChars = true;

  // Special characters allowed
  static const String specialChars = '!@#\$%^&*()_+-=[]{}|;:,.<>?';

  // Common passwords to block
  static const List<String> commonPasswords = [
    'password',
    '12345678',
    '123456789',
    'qwerty',
    'abc123',
    'password1',
    '1234567890',
    'iloveyou',
    'admin123',
    'welcome123',
    'monkey123',
    'dragon123',
    'master123',
    'letmein123',
    'login123',
    'passw0rd',
    'trustno1',
  ];

  /// Validate password against all rules
  static PasswordValidationResult validate(String password) {
    final errors = <String>[];
    final suggestions = <String>[];

    // Check length
    if (password.length < minLength) {
      errors.add('Password harus minimal $minLength karakter');
      suggestions.add('Tambahkan ${minLength - password.length} karakter lagi');
    } else if (password.length > maxLength) {
      errors.add('Password maksimal $maxLength karakter');
    }

    // Check uppercase
    if (requireUppercase && !password.contains(RegExp(r'[A-Z]'))) {
      errors.add('Password harus mengandung huruf besar');
      suggestions.add('Tambahkan huruf besar (A-Z)');
    }

    // Check lowercase
    if (requireLowercase && !password.contains(RegExp(r'[a-z]'))) {
      errors.add('Password harus mengandung huruf kecil');
      suggestions.add('Tambahkan huruf kecil (a-z)');
    }

    // Check numbers
    if (requireNumbers && !password.contains(RegExp(r'[0-9]'))) {
      errors.add('Password harus mengandung angka');
      suggestions.add('Tambahkan angka (0-9)');
    }

    // Check special characters
    if (requireSpecialChars &&
        !password.contains(RegExp(r'[!@#\$%^&*()_+\-=\[\]{}|;:,.<>?]'))) {
      errors.add('Password harus mengandung karakter khusus');
      suggestions.add('Tambahkan simbol (!@#\$%^&*...)');
    }

    // Check common passwords
    if (commonPasswords.contains(password.toLowerCase())) {
      errors.add('Password terlalu umum. Silakan pilih yang lebih unik');
      suggestions.add('Hindari kata-kata umum atau urutan keyboard');
    }

    // Check sequential characters
    if (_hasSequentialChars(password)) {
      errors.add('Password tidak boleh mengandung karakter berurutan');
      suggestions.add('Hindari urutan seperti "abc" atau "123"');
    }

    // Check repeated characters
    if (_hasRepeatedChars(password)) {
      errors.add('Password tidak boleh mengulang karakter lebih dari 3 kali');
      suggestions.add('Hindari karakter berulang seperti "aaaa"');
    }

    // Calculate strength score
    final score = _calculateStrength(password, errors);

    return PasswordValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      suggestions: suggestions,
      strength: score,
      strengthLabel: _getStrengthLabel(score),
      strengthColor: _getStrengthColor(score),
    );
  }

  /// Check for sequential characters
  static bool _hasSequentialChars(String password) {
    final lower = password.toLowerCase();
    const sequences = [
      'abcdefghijklmnopqrstuvwxyz',
      '01234567890',
      'qwertyuiop',
      'asdfghjkl',
      'zxcvbnm',
    ];

    for (final seq in sequences) {
      for (var i = 0; i < seq.length - 2; i++) {
        if (lower.contains(seq.substring(i, i + 3))) {
          return true;
        }
      }
    }

    // Check reverse sequences
    for (final seq in sequences) {
      final reversed = seq.split('').reversed.join();
      for (var i = 0; i < reversed.length - 2; i++) {
        if (lower.contains(reversed.substring(i, i + 3))) {
          return true;
        }
      }
    }

    return false;
  }

  /// Check for repeated characters
  static bool _hasRepeatedChars(String password) {
    var count = 1;
    var lastChar = '';

    for (final char in password.split('')) {
      if (char == lastChar) {
        count++;
        if (count > 3) return true;
      } else {
        count = 1;
        lastChar = char;
      }
    }

    return false;
  }

  /// Calculate password strength (0-100)
  static int _calculateStrength(String password, List<String> errors) {
    var score = 0;

    // Length scoring (max 30 points)
    score += (password.length * 2).clamp(0, 30);

    // Character variety (max 40 points)
    if (password.contains(RegExp(r'[a-z]'))) score += 10;
    if (password.contains(RegExp(r'[A-Z]'))) score += 10;
    if (password.contains(RegExp(r'[0-9]'))) score += 10;
    if (password.contains(RegExp(r'[!@#\$%^&*()_+\-=\[\]{}|;:,.<>?]')))
      score += 10;

    // Penalty for errors
    score -= errors.length * 5;

    return score.clamp(0, 100);
  }

  static String _getStrengthLabel(int score) {
    if (score >= 80) return 'Sangat Kuat';
    if (score >= 60) return 'Kuat';
    if (score >= 40) return 'Sedang';
    if (score >= 20) return 'Lemah';
    return 'Sangat Lemah';
  }

  static String _getStrengthColor(int score) {
    if (score >= 80) return '#00C853'; // Green
    if (score >= 60) return '#7CB342'; // Light Green
    if (score >= 40) return '#FFD600'; // Yellow
    if (score >= 20) return '#FF9800'; // Orange
    return '#F44336'; // Red
  }

  /// Generate a secure password
  static String generatePassword({
    int length = 16,
    bool includeUppercase = true,
    bool includeLowercase = true,
    bool includeNumbers = true,
    bool includeSpecial = true,
  }) {
    const uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const lowercase = 'abcdefghijklmnopqrstuvwxyz';
    const numbers = '0123456789';
    const special = '!@#\$%^&*';

    var chars = '';
    if (includeUppercase) chars += uppercase;
    if (includeLowercase) chars += lowercase;
    if (includeNumbers) chars += numbers;
    if (includeSpecial) chars += special;

    if (chars.isEmpty) chars = lowercase + numbers;

    final random = DateTime.now().millisecondsSinceEpoch;
    final password = StringBuffer();

    // Ensure at least one of each required type
    if (includeUppercase) {
      password.write(uppercase[random % uppercase.length]);
    }
    if (includeLowercase) {
      password.write(lowercase[(random ~/ 10) % lowercase.length]);
    }
    if (includeNumbers) {
      password.write(numbers[(random ~/ 100) % numbers.length]);
    }
    if (includeSpecial) {
      password.write(special[(random ~/ 1000) % special.length]);
    }

    // Fill remaining length
    for (var i = password.length; i < length; i++) {
      password.write(chars[(random * (i + 1)) % chars.length]);
    }

    // Shuffle
    final list = password.toString().split('');
    list.shuffle();
    return list.join();
  }
}

/// Result of password validation
class PasswordValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<String> suggestions;
  final int strength;
  final String strengthLabel;
  final String strengthColor;

  PasswordValidationResult({
    required this.isValid,
    required this.errors,
    required this.suggestions,
    required this.strength,
    required this.strengthLabel,
    required this.strengthColor,
  });
}
