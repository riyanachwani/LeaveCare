import 'package:flutter_test/flutter_test.dart';
import 'package:leavecare/utils/names.dart';

void main() {
  group('firstNameFromEmail', () {
    test('uses the first part of a dotted address', () {
      expect(firstNameFromEmail('priya.sharma@acme.co'), 'Priya');
    });

    test('handles a single word and odd casing', () {
      expect(firstNameFromEmail('RAHUL@acme.co'), 'Rahul');
    });

    test('drops digits from the name', () {
      expect(firstNameFromEmail('meera99@acme.co'), 'Meera');
    });

    test('is empty when there is nothing usable', () {
      expect(firstNameFromEmail(''), '');
      expect(firstNameFromEmail('1234@acme.co'), '');
    });
  });

  group('initialsFromEmail', () {
    test('takes the first letter of the first two parts', () {
      expect(initialsFromEmail('priya.sharma@acme.co'), 'PS');
      expect(initialsFromEmail('anita_k_rao@acme.co'), 'AK');
    });

    test('uses one letter for a single word', () {
      expect(initialsFromEmail('rahul@acme.co'), 'R');
    });

    test('falls back to a question mark', () {
      expect(initialsFromEmail(''), '?');
    });
  });
}
