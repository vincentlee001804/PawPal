import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// One-shot GPS access for Explore (FR-EXP-04). Requested only when the
/// user asks for "my location" — never on screen load — and used for a
/// single position fix: no position stream, no background access
/// (AGENTS.md hard rule 11).
///
/// Kept behind an injectable provider so widget/controller tests do not
/// need to mock the platform channels.
final locationServiceProvider =
    Provider<LocationService>((ref) => LocationService());

class LocationService {
  /// Current position, or null when permission is denied / services are
  /// off — the caller falls back to the town picker (FR-EXP-05/06).
  /// Any geolocator failure also yields null; it must never crash the
  /// picker flow.
  ///
  /// The fresh fix is bounded by a time limit: emulators with no live
  /// satellite feed otherwise hang the request forever (spotted live:
  /// tapping "Use my current location" did nothing at all). On timeout
  /// we fall back to a recent last-known position before giving up.
  Future<Position?> currentPosition() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } on TimeoutException {
        final last = await Geolocator.getLastKnownPosition();
        final age =
            last == null ? null : DateTime.now().difference(last.timestamp);
        if (last != null && age! < const Duration(minutes: 5)) {
          return last;
        }
        return null;
      }
    } catch (_) {
      return null;
    }
  }
}
