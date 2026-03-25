import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/core/utils/password_policy.dart';

void main() {
  group('PasswordPolicy', () {
    group('validate', () {
      test('should reject password less than 12 characters', () {
        final result = PasswordPolicy.validate('Pass123!');
        expect(result.isValid, isFalse);
        expect(result.errors, contains('Password harus minimal 12 karakter'));
      });

      test('should reject password without uppercase', () {
        final result = PasswordPolicy.validate('password123');
        expect(result.isValid, isFalse);
        expect(result.errors.any((e) => e.contains('huruf besar')), isTrue);
      });

      test('should reject password without lowercase', () {
        final result = PasswordPolicy.validate('PASSWORD123!@');
        expect(result.isValid, isFalse);
        expect(
          result.errors,
          contains('Password harus mengandung huruf kecil'),
        );
      });

      test('should reject password without numbers', () {
        final password = 'Password!@#\$%^';
        final result = PasswordPolicy.validate(password);
        expect(result.isValid, isFalse);
        expect(result.errors, contains('Password harus mengandung angka'));
      });

      test('should reject password without special characters', () {
        final result = PasswordPolicy.validate('Password123');
        expect(result.isValid, isFalse);
        expect(
          result.errors,
          contains('Password harus mengandung karakter khusus'),
        );
      });

      test('should reject common passwords', () {
        final result = PasswordPolicy.validate('password123');
        expect(result.isValid, isFalse);
        expect(result.errors, isNotEmpty);
      });

      test('should reject sequential characters', () {
        final result = PasswordPolicy.validate('Password123abc');
        expect(result.isValid, isFalse);
        expect(
          result.errors,
          contains('Password tidak boleh mengandung karakter berurutan'),
        );
      });

      test('should accept valid password', () {
        final result = PasswordPolicy.validate('SecurePass159!');
        expect(result.isValid, isTrue);
        expect(result.errors, isEmpty);
      });

      test('should calculate correct strength for weak password', () {
        final result = PasswordPolicy.validate('abc');
        expect(result.strength, lessThan(40));
        expect(result.strengthLabel, 'Sangat Lemah');
      });

      test('should calculate correct strength for strong password', () {
        final result = PasswordPolicy.validate('MySecurePassword123!@#');
        expect(result.strength, greaterThanOrEqualTo(60));
      });
    });

    group('generatePassword', () {
      test('should generate password with default length', () {
        final password = PasswordPolicy.generatePassword();
        expect(password.length, equals(16));
      });

      test('should generate password with custom length', () {
        final password = PasswordPolicy.generatePassword(length: 24);
        expect(password.length, equals(24));
      });

      test('should include uppercase when specified', () {
        final password = PasswordPolicy.generatePassword(
          includeUppercase: true,
        );
        expect(password.contains(RegExp(r'[A-Z]')), isTrue);
      });

      test('should include lowercase when specified', () {
        final password = PasswordPolicy.generatePassword(
          includeLowercase: true,
        );
        expect(password.contains(RegExp(r'[a-z]')), isTrue);
      });

      test('should include numbers when specified', () {
        final password = PasswordPolicy.generatePassword(includeNumbers: true);
        expect(password.contains(RegExp(r'[0-9]')), isTrue);
      });

      test('should include special characters when specified', () {
        final password = PasswordPolicy.generatePassword(includeSpecial: true);
        expect(password.contains(RegExp(r'[!@#$%^&*]')), isTrue);
      });
    });
  });

  group('PasswordValidationResult', () {
    test('should have correct properties', () {
      final result = PasswordPolicy.validate('ValidPass123!');
      expect(result.isValid, isA<bool>());
      expect(result.errors, isA<List<String>>());
      expect(result.suggestions, isA<List<String>>());
      expect(result.strength, isA<int>());
      expect(result.strengthLabel, isA<String>());
      expect(result.strengthColor, isA<String>());
    });
  });
}
