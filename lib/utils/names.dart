// Helpers that turn an email address into something friendly to show,
// since LeaveCare only stores the user's email and not their name.

List<String> _nameParts(String email) {
  final local = email.split('@').first.trim();
  return local
      .split(RegExp(r'[._\-+]+'))
      .where((part) => part.isNotEmpty && RegExp(r'[a-zA-Z]').hasMatch(part))
      .toList();
}

String _capitalise(String word) =>
    word[0].toUpperCase() + word.substring(1).toLowerCase();

/// "priya.sharma@acme.co" -> "Priya". Empty when nothing usable is found.
String firstNameFromEmail(String email) {
  final parts = _nameParts(email);
  if (parts.isEmpty) return '';
  return _capitalise(parts.first.replaceAll(RegExp(r'[0-9]'), ''));
}

/// "priya.sharma@acme.co" -> "PS", "rahul@acme.co" -> "R", "" -> "?".
String initialsFromEmail(String email) {
  final parts = _nameParts(email);
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}
