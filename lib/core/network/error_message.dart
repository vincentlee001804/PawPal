/// Converts repository/controller exceptions into short user-facing text
/// without raw PostgREST class names, SQL constraint/table names or Dart
/// `Bad state:` / `Exception:` prefixes (FR-OFF-02, FR-SCH-12/13 UX).
String cleanErrorMessage(Object error) {
  final raw = error is String ? error : error.toString();

  if (raw.startsWith('PostgrestException') || raw.startsWith('PostgRESTException')) {
    final code = RegExp(r'\bcode:\s*([A-Za-z0-9]+)').firstMatch(raw)?.group(1);
    switch (code) {
      case '23505':
        return 'This time already has an entry. Choose a different time or scope.';
      case '23502':
        return 'Some required details are missing. Please review the form and try again.';
      case '23503':
        return 'This item is used by other saved records and could not be changed that way.';
      case '42501':
        return "You don't have permission to make this change.";
    }
    final m = RegExp(r'message:\s*(.+?)(?:,\s*code:|\))').firstMatch(raw);
    final msg = m?.group(1)?.trim();
    if (msg != null &&
        msg.isNotEmpty &&
        !msg.contains('constraint') &&
        !msg.contains('column "')) {
      return msg;
    }
    return 'Could not complete this action. Check your connection and try again.';
  }

  var cleaned = raw.trim();
  var stripped = true;
  while (stripped) {
    stripped = false;
    for (final prefix in [
      'Exception: ',
      'StateError: ',
      'Bad state: ',
      'FormatException: ',
    ]) {
      if (cleaned.startsWith(prefix)) {
        cleaned = cleaned.substring(prefix.length).trimLeft();
        stripped = true;
      }
    }
  }

  cleaned = cleaned.replaceAll(RegExp(r'\s*\((?:FR|NFR)-[A-Za-z0-9-]+\)'), '');

  if (cleaned.contains('SocketException') ||
      cleaned.contains('ClientException') ||
      cleaned.contains('TimeoutException') ||
      cleaned.contains('Failed host lookup')) {
    return 'Connection problem. Check your internet and try again.';
  }

  return cleaned.isEmpty ? 'Something went wrong. Please try again.' : cleaned;
}
