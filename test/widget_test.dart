import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/core/utils/validation_utils.dart';

void main() {
  group('Validation Utils Tests', () {
    test('Email validation - valid emails', () {
      expect(ValidationUtils.validateEmail('test@example.com'), isNull);
      expect(ValidationUtils.validateEmail('user.name@domain.co.id'), isNull);
    });

    test('Email validation - invalid emails', () {
      expect(ValidationUtils.validateEmail('invalid'), isNotNull);
      expect(ValidationUtils.validateEmail(''), isNotNull);
      expect(ValidationUtils.validateEmail('not@email'), isNotNull);
    });

    test('Phone validation - valid phones', () {
      expect(ValidationUtils.validatePhone('+62812345678'), isNull);
      expect(ValidationUtils.validatePhone('081234567890'), isNull);
    });

    test('Phone validation - invalid phones', () {
      expect(ValidationUtils.validatePhone('123'), isNotNull);
      expect(ValidationUtils.validatePhone('abc'), isNotNull);
    });

    test('Password validation', () {
      expect(ValidationUtils.validatePassword('123456'), isNull);
      expect(ValidationUtils.validatePassword('12345'), isNotNull);
    });

    test('Required field validation', () {
      expect(ValidationUtils.validateRequired('Hello'), isNull);
      expect(ValidationUtils.validateRequired(''), isNotNull);
      expect(ValidationUtils.validateRequired(null), isNotNull);
    });

    test('Name validation', () {
      expect(ValidationUtils.validateName('John Doe'), isNull);
      expect(ValidationUtils.validateName('A'), isNotNull);
      expect(ValidationUtils.validateName(''), isNotNull);
    });

    test('Age validation', () {
      expect(ValidationUtils.validateAge('25'), isNull);
      expect(ValidationUtils.validateAge('16'), isNotNull);
      expect(ValidationUtils.validateAge('150'), isNotNull);
    });
  });

  group('Edge Cases', () {
    test('Handle null inputs', () {
      expect(ValidationUtils.validateEmail(null), isNotNull);
      expect(ValidationUtils.validatePhone(null), isNotNull);
      expect(ValidationUtils.validateRequired(null), isNotNull);
    });

    test('Handle empty strings', () {
      expect(ValidationUtils.validateEmail(''), isNotNull);
      expect(ValidationUtils.validatePhone(''), isNotNull);
      expect(ValidationUtils.validateRequired(''), isNotNull);
    });
  });

  group('Form Helpers Tests', () {
    test('Get registration validators', () {
      final validators = FormHelpers.getRegistrationValidators(
        email: 'test@example.com',
        password: '123456',
        confirmPassword: '123456',
        fullName: 'John Doe',
        selectedJK: 'Laki-laki',
        selectedPendidikan: 'S1',
        selectedStatus: 'Belum Menikah',
        selectedUmur: '25',
      );

      expect(validators['email'], isNotNull);
      expect(validators['password'], isNotNull);
      expect(validators['fullName'], isNotNull);
    });

    test('Get login validators', () {
      final validators = FormHelpers.getLoginValidators(
        email: 'test@example.com',
        password: '123456',
      );

      expect(validators['email'], isNotNull);
      expect(validators['password'], isNotNull);
    });
  });
}
