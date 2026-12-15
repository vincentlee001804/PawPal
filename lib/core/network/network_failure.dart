import 'dart:async';
import 'dart:io';

import 'package:gotrue/gotrue.dart';
import 'package:http/http.dart';

/// Distinguishes "the backend could not be reached" from real errors.
///
/// connectivity_plus only reports that the device has a network interface,
/// not that Supabase answers (SRS §9.1): a paused project, DNS failure or
/// captive portal all look "online". Repositories use this to fall back to
/// the read-only cache the same way they do for genuine offline reads
/// (FR-OFF-01). Anything not matched here stays a genuine error.
bool isNetworkFailure(Object error) {
  if (error is SocketException) return true;
  if (error is ClientException) return true;
  if (error is TimeoutException) return true;

  /// Thrown by gotrue when e.g. the token-refresh call cannot complete —
  /// surfaced by supabase-dart as "aborting api request".
  if (error is AuthRetryableFetchException) return true;
  return false;
}
