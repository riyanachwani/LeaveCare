/// Turns a Firebase Auth error code into a message a user can act on.
String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'That email address is not valid.';
    case 'user-disabled':
      return 'This account has been disabled. Please contact your admin.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Incorrect email or password. Please try again.';
    case 'email-already-in-use':
      return 'An account already exists for this email. Try logging in.';
    case 'weak-password':
      return 'That password is too weak. Use at least 6 characters.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a moment and try again.';
    case 'network-request-failed':
      return 'No internet connection. Check your network and try again.';
    case 'operation-not-allowed':
      return 'Email and password sign-in is not enabled for this app.';
    default:
      return 'Something went wrong. Please try again.';
  }
}
