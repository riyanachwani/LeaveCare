import 'package:flutter_test/flutter_test.dart';
import 'package:leavecare/utils/validators.dart';

void main() {
  group('Validators.required', () {
    test('rejects null, empty and blank values', () {
      expect(Validators.required(null, 'Name'), 'Name cannot be empty');
      expect(Validators.required('', 'Name'), 'Name cannot be empty');
      expect(Validators.required('   ', 'Name'), 'Name cannot be empty');
    });

    test('accepts a filled value', () {
      expect(Validators.required('Riya', 'Name'), isNull);
    });
  });

  group('Validators.email', () {
    test('accepts valid addresses, ignoring surrounding spaces', () {
      expect(Validators.email('lead@company.com'), isNull);
      expect(Validators.email('  first.last@team.co.in '), isNull);
    });

    test('rejects malformed addresses', () {
      expect(Validators.email('lead'), 'Enter a valid email address');
      expect(Validators.email('lead@company'), 'Enter a valid email address');
      expect(
          Validators.email('le ad@company.com'), 'Enter a valid email address');
    });

    test('uses the field name when empty', () {
      expect(Validators.email('', fieldName: 'Supervisor email'),
          'Supervisor email cannot be empty');
    });
  });

  group('Validators.password', () {
    test('requires at least six characters', () {
      expect(Validators.password('12345'),
          'Password must be at least 6 characters');
      expect(Validators.password('123456'), isNull);
    });

    test('requires a value', () {
      expect(Validators.password(''), 'Password cannot be empty');
    });
  });

  group('Validators.confirmPassword', () {
    test('must match the password', () {
      expect(Validators.confirmPassword('secret1', 'secret2'),
          'Passwords do not match');
      expect(Validators.confirmPassword('secret1', 'secret1'), isNull);
    });
  });

  group('Validators.dateRange', () {
    final start = DateTime(2026, 12, 10);

    test('allows the same day and later end dates', () {
      expect(Validators.dateRange(start, DateTime(2026, 12, 10)), isNull);
      expect(Validators.dateRange(start, DateTime(2026, 12, 12)), isNull);
    });

    test('rejects an end date before the start date', () {
      expect(Validators.dateRange(start, DateTime(2026, 12, 9)),
          'End date cannot be before the start date');
    });

    test('ignores missing dates', () {
      expect(Validators.dateRange(null, start), isNull);
      expect(Validators.dateRange(start, null), isNull);
    });
  });
}
