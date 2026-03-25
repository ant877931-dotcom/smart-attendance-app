import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/core/utils/validation_utils.dart';

void main() {
  group('ValidationUtils', () {
    test('should validate email correctly', () {
      expect(ValidationUtils.isValidEmail('test@example.com'), true);
      expect(ValidationUtils.isValidEmail('invalid.email'), false);
      expect(ValidationUtils.isValidEmail(''), false);
    });

    test('should validate phone number correctly', () {
      expect(ValidationUtils.isValidPhoneNumber('081234567890'), true);
      expect(ValidationUtils.isValidPhoneNumber('abc123456789'), false);
      expect(ValidationUtils.isValidPhoneNumber(''), false);
    });

    test('should validate password correctly', () {
      expect(ValidationUtils.isValidPassword('StrongPass123!'), true);
      expect(ValidationUtils.isValidPassword('password123'), false);
      expect(ValidationUtils.isValidPassword(''), false);
    });

    test('should validate name correctly', () {
      expect(ValidationUtils.isValidName('John Doe'), true);
      expect(ValidationUtils.isValidName(''), false);
      expect(ValidationUtils.isValidName('123'), false);
    });

    test('should validate NIP correctly', () {
      expect(ValidationUtils.isValidNIP('123456789012'), true);
      expect(ValidationUtils.isValidNIP('1234567890'), false);
      expect(ValidationUtils.isValidNIP(''), false);
    });

    test('should validate organization name correctly', () {
      expect(ValidationUtils.isValidOrganizationName('PT. Contoh'), true);
      expect(ValidationUtils.isValidOrganizationName('123'), false);
      expect(ValidationUtils.isValidOrganizationName(''), false);
    });

    test('should validate organization code correctly', () {
      expect(ValidationUtils.isValidOrganizationCode('ORG123'), true);
      expect(ValidationUtils.isValidOrganizationCode(''), false);
    });

    test('should validate location name correctly', () {
      expect(ValidationUtils.isValidLocationName('Kantor Pusat'), true);
      expect(ValidationUtils.isValidLocationName(''), false);
    });

    test('should validate latitude correctly', () {
      expect(ValidationUtils.isValidLatitude(-90.0), true);
      expect(ValidationUtils.isValidLatitude(90.0), true);
      expect(ValidationUtils.isValidLatitude(-90.000001), false);
      expect(ValidationUtils.isValidLatitude(90.000001), false);
    });

    test('should validate longitude correctly', () {
      expect(ValidationUtils.isValidLongitude(-180.0), true);
      expect(ValidationUtils.isValidLongitude(180.0), true);
      expect(ValidationUtils.isValidLongitude(-180.000001), false);
      expect(ValidationUtils.isValidLongitude(180.000001), false);
    });

    test('should validate radius correctly', () {
      expect(ValidationUtils.isValidRadius(1.0), true);
      expect(ValidationUtils.isValidRadius(0.0), false);
      expect(ValidationUtils.isValidRadius(-1.0), false);
    });

    test('should validate date range correctly', () {
      final startDate = DateTime(2024, 1, 1);
      final endDate = DateTime(2024, 1, 31);
      expect(ValidationUtils.isValidDateRange(startDate, endDate), true);
      expect(ValidationUtils.isValidDateRange(endDate, startDate), false);
    });

    test('should validate time range correctly', () {
      final startTime = TimeOfDay(hour: 9, minute: 0);
      final endTime = TimeOfDay(hour: 17, minute: 0);
      expect(ValidationUtils.isValidTimeRange(startTime, endTime), true);
      expect(ValidationUtils.isValidTimeRange(endTime, startTime), false);
    });

    test('should validate date correctly', () {
      expect(ValidationUtils.isValidDate(DateTime(2024, 1, 1)), true);
    });

    test('should validate time correctly', () {
      expect(
        ValidationUtils.isValidTime(TimeOfDay(hour: 12, minute: 30)),
        true,
      );
      expect(
        ValidationUtils.isValidTime(TimeOfDay(hour: 24, minute: 0)),
        false,
      );
      expect(
        ValidationUtils.isValidTime(TimeOfDay(hour: 23, minute: 60)),
        false,
      );
    });

    test('should validate numeric string correctly', () {
      expect(ValidationUtils.isValidNumericString('123'), true);
      expect(ValidationUtils.isValidNumericString('123.45'), true);
      expect(ValidationUtils.isValidNumericString('abc'), false);
      expect(ValidationUtils.isValidNumericString(''), false);
    });

    test('should validate alphanumeric string correctly', () {
      expect(ValidationUtils.isValidAlphanumericString('abc123'), true);
      expect(ValidationUtils.isValidAlphanumericString('abc@123'), false);
      expect(ValidationUtils.isValidAlphanumericString(''), false);
    });

    test('should validate special characters correctly', () {
      expect(ValidationUtils.hasSpecialCharacters('abc123!@#'), true);
      expect(ValidationUtils.hasSpecialCharacters('abc123'), false);
      expect(ValidationUtils.hasSpecialCharacters(''), false);
    });

    test('should validate uppercase letters correctly', () {
      expect(ValidationUtils.hasUppercaseLetters('ABC123'), true);
      expect(ValidationUtils.hasUppercaseLetters('abc123'), false);
      expect(ValidationUtils.hasUppercaseLetters(''), false);
    });

    test('should validate lowercase letters correctly', () {
      expect(ValidationUtils.hasLowercaseLetters('abc123'), true);
      expect(ValidationUtils.hasLowercaseLetters('ABC123'), false);
      expect(ValidationUtils.hasLowercaseLetters(''), false);
    });

    test('should validate numbers correctly', () {
      expect(ValidationUtils.hasNumbers('abc123'), true);
      expect(ValidationUtils.hasNumbers('abc'), false);
      expect(ValidationUtils.hasNumbers(''), false);
    });

    test('should validate length correctly', () {
      expect(ValidationUtils.isValidLength('abc', 3, 5), true);
      expect(ValidationUtils.isValidLength('ab', 3, 5), false);
      expect(ValidationUtils.isValidLength('abcdef', 3, 5), false);
    });

    test('should validate empty string correctly', () {
      expect(ValidationUtils.isNotEmpty('abc'), true);
      expect(ValidationUtils.isNotEmpty(''), false);
      expect(ValidationUtils.isNotEmpty('   '), false);
    });

    test('should validate whitespace correctly', () {
      expect(ValidationUtils.hasWhitespace('abc def'), true);
      expect(ValidationUtils.hasWhitespace('abc'), false);
      expect(ValidationUtils.hasWhitespace(''), false);
    });

    test('should validate URL correctly', () {
      expect(ValidationUtils.isValidUrl('https://example.com'), true);
    });

    test('should validate IP address correctly', () {
      expect(ValidationUtils.isValidIpAddress('192.168.1.1'), true);
      expect(ValidationUtils.isValidIpAddress('256.0.0.1'), false);
      expect(ValidationUtils.isValidIpAddress(''), false);
    });

    test('should validate MAC address correctly', () {
      expect(ValidationUtils.isValidMacAddress('00:11:22:33:44:55'), true);
      expect(ValidationUtils.isValidMacAddress('00:11:22:33:44'), false);
      expect(ValidationUtils.isValidMacAddress(''), false);
    });

    test('should validate credit card number correctly', () {
      expect(ValidationUtils.isValidCreditCard('4532015112830366'), true);
      expect(ValidationUtils.isValidCreditCard('123'), false);
      expect(ValidationUtils.isValidCreditCard(''), false);
    });

    test('should validate postal code correctly', () {
      expect(ValidationUtils.isValidPostalCode('12345'), true);
      expect(ValidationUtils.isValidPostalCode('1234'), false);
      expect(ValidationUtils.isValidPostalCode(''), false);
    });

    test('should validate social security number correctly', () {
      expect(ValidationUtils.isValidSocialSecurityNumber('123-45-6789'), true);
      expect(ValidationUtils.isValidSocialSecurityNumber('12-34-56789'), false);
      expect(ValidationUtils.isValidSocialSecurityNumber(''), false);
    });

    test('should validate ISBN correctly', () {
      expect(ValidationUtils.isValidIsbn('978-0-306-40615-7'), true);
      expect(ValidationUtils.isValidIsbn('123-4-567-89012-3'), false);
      expect(ValidationUtils.isValidIsbn(''), false);
    });

    test('should validate UUID correctly', () {
      expect(
        ValidationUtils.isValidUuid('550e8400-e29b-41d4-a716-446655440000'),
        true,
      );
      expect(
        ValidationUtils.isValidUuid('550e8400-e29b-41d4-a716-44665544000'),
        false,
      );
      expect(ValidationUtils.isValidUuid(''), false);
    });

    test('should validate hex color correctly', () {
      expect(ValidationUtils.isValidHexColor('#FFFFFF'), true);
      expect(ValidationUtils.isValidHexColor('#FFF'), true);
      expect(ValidationUtils.isValidHexColor('#GG0000'), false);
      expect(ValidationUtils.isValidHexColor(''), false);
    });

    test('should validate RGB color correctly', () {
      expect(ValidationUtils.isValidRgbColor('rgb(255, 255, 255)'), true);
      expect(ValidationUtils.isValidRgbColor('rgb(256, 0, 0)'), false);
      expect(ValidationUtils.isValidRgbColor(''), false);
    });

    test('should validate HSL color correctly', () {
      expect(ValidationUtils.isValidHslColor('hsl(0, 100%, 50%)'), true);
      expect(ValidationUtils.isValidHslColor('hsl(361, 100%, 50%)'), false);
      expect(ValidationUtils.isValidHslColor(''), false);
    });

    test('should validate file extension correctly', () {
      expect(ValidationUtils.isValidFileExtension('file.txt', ['txt']), true);
      expect(
        ValidationUtils.isValidFileExtension('file.pdf', ['pdf', 'doc']),
        true,
      );
      expect(ValidationUtils.isValidFileExtension('file.jpg', ['pdf']), false);
      expect(ValidationUtils.isValidFileExtension('', ['txt']), false);
    });

    test('should validate file size correctly', () {
      expect(ValidationUtils.isValidFileSize(1024, 512, 2048), true);
      expect(ValidationUtils.isValidFileSize(512, 1024, 2048), false);
      expect(ValidationUtils.isValidFileSize(0, 1, 1024), false);
    });

    test('should validate file name correctly', () {
      expect(ValidationUtils.isValidFileName('file.txt'), true);
      expect(ValidationUtils.isValidFileName('file'), true);
      expect(ValidationUtils.isValidFileName(''), false);
    });

    test('should validate directory path correctly', () {
      expect(ValidationUtils.isValidDirectoryPath('/home/user'), true);
      expect(
        ValidationUtils.isValidDirectoryPath('/home/user/documents'),
        true,
      );
      expect(ValidationUtils.isValidDirectoryPath(''), false);
    });

    test('should validate file path correctly', () {
      expect(ValidationUtils.isValidFilePath('/home/user/file.txt'), true);
      expect(
        ValidationUtils.isValidFilePath('/home/user/documents/file.txt'),
        true,
      );
      expect(ValidationUtils.isValidFilePath(''), false);
    });

    test('should validate query parameters correctly', () {
      expect(ValidationUtils.isValidQueryParameters({'key': 'value'}), true);
      expect(ValidationUtils.isValidQueryParameters({}), true);
      expect(ValidationUtils.isValidQueryParameters({'': 'value'}), false);
      expect(ValidationUtils.isValidQueryParameters({'key': ''}), false);
    });

    test('should validate headers correctly', () {
      expect(
        ValidationUtils.isValidHeaders({'Content-Type': 'application/json'}),
        true,
      );
      expect(ValidationUtils.isValidHeaders({}), true);
      expect(ValidationUtils.isValidHeaders({'': 'value'}), false);
      expect(ValidationUtils.isValidHeaders({'key': ''}), false);
    });

    test('should validate body correctly', () {
      expect(ValidationUtils.isValidBody({'key': 'value'}), true);
      expect(ValidationUtils.isValidBody({}), true);
      expect(ValidationUtils.isValidBody({'': 'value'}), false);
      expect(ValidationUtils.isValidBody({'key': ''}), false);
    });

    test('should validate request correctly', () {
      expect(
        ValidationUtils.isValidRequest('GET', 'https://example.com', {}, {}),
        true,
      );
      expect(
        ValidationUtils.isValidRequest('', 'https://example.com', {}, {}),
        false,
      );
      expect(ValidationUtils.isValidRequest('GET', '', {}, {}), false);
    });

    test('should validate response correctly', () {
      expect(
        ValidationUtils.isValidResponse(
          200,
          {'Content-Type': 'application/json'},
          {'key': 'value'},
        ),
        true,
      );
      expect(ValidationUtils.isValidResponse(0, {}, {}), false);
      expect(ValidationUtils.isValidResponse(600, {}, {}), false);
    });

    test('should validate API endpoint correctly', () {
      expect(
        ValidationUtils.isValidApiEndpoint('https://api.example.com'),
        true,
      );
      expect(
        ValidationUtils.isValidApiEndpoint('https://api.example.com/v1/users'),
        true,
      );
      expect(ValidationUtils.isValidApiEndpoint('not-a-url'), false);
      expect(ValidationUtils.isValidApiEndpoint(''), false);
    });

    test('should validate API method correctly', () {
      expect(ValidationUtils.isValidApiMethod('GET'), true);
      expect(ValidationUtils.isValidApiMethod('POST'), true);
      expect(ValidationUtils.isValidApiMethod('INVALID'), false);
      expect(ValidationUtils.isValidApiMethod(''), false);
    });

    test('should validate API version correctly', () {
      expect(ValidationUtils.isValidApiVersion('v1'), true);
      expect(ValidationUtils.isValidApiVersion('v2'), true);
      expect(ValidationUtils.isValidApiVersion('v1.0'), true);
      expect(ValidationUtils.isValidApiVersion('v1.0.0'), true);
      expect(ValidationUtils.isValidApiVersion('invalid'), false);
      expect(ValidationUtils.isValidApiVersion(''), false);
    });
  });
}
