import 'package:flutter_test/flutter_test.dart';
import 'package:leavecare/utils/auth_errors.dart';

void main() {
  test('wrong email or password gives the same message', () {
    const message = 'Incorrect email or password. Please try again.';
    expect(authErrorMessage('user-not-found'), message);
    expect(authErrorMessage('wrong-password'), message);
    expect(authErrorMessage('invalid-credential'), message);
  });

  test('network and rate-limit errors are explained', () {
    expect(authErrorMessage('network-request-failed'),
        contains('No internet connection'));
    expect(authErrorMessage('too-many-requests'), contains('Too many'));
  });

  test('signup errors are explained', () {
    expect(
        authErrorMessage('email-already-in-use'), contains('already exists'));
    expect(authErrorMessage('weak-password'), contains('at least 6'));
  });

  test('unknown codes fall back to a general message', () {
    expect(authErrorMessage('something-new'),
        'Something went wrong. Please try again.');
  });
}
