import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';

/// Shared in-memory cache of photo futures keyed by storage path. Caching the
/// future shares one download across concurrent widgets and keeps the Future
/// identity stable across rebuilds (so FutureBuilder never resets). Failed
/// (null) downloads are evicted once complete so the next build retries and
/// recovers after reconnect. Bounded to a small map for low-RAM devices; new
/// uploads use timestamped storage paths, so entries never go stale.
final _petPhotoFutures = <String, Future<Uint8List?>>{};
const _maxPhotoFutures = 60;

Future<Uint8List?> _resolvePhoto(WidgetRef ref, String path) {
  final cached = _petPhotoFutures[path];
  if (cached != null) return cached;
  final future = ref.read(petsRepositoryProvider).downloadPetPhoto(path);
  if (_petPhotoFutures.length >= _maxPhotoFutures) {
    _petPhotoFutures.remove(_petPhotoFutures.keys.first);
  }
  _petPhotoFutures[path] = future;
  future.then((bytes) {
    if (bytes == null && identical(_petPhotoFutures[path], future)) {
      _petPhotoFutures.remove(path);
    }
  }, onError: (_) {
    if (identical(_petPhotoFutures[path], future)) {
      _petPhotoFutures.remove(path);
    }
  });
  return future;
}

String _speciesEmoji(String species) => species == 'Cat' ? '🐱' : '🐶';

/// Cover-fit photo for the family-grid tile. The 'pet-photos' bucket is
/// private (FR-FILE-06), so bytes come through the authenticated API,
/// never a public URL. Falls back to the species emoji when absent.
class PetPhotoImage extends ConsumerWidget {
  const PetPhotoImage({
    super.key,
    required this.photoPath,
    required this.fallbackSpecies,
    this.borderRadius = BorderRadius.zero,
    this.emojiSize = 40,
  });

  final String? photoPath;
  final String fallbackSpecies;
  final BorderRadius borderRadius;
  final double emojiSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget fallback() => Center(
      child: Text(
        _speciesEmoji(fallbackSpecies),
        style: TextStyle(fontSize: emojiSize),
      ),
    );
    final path = photoPath;
    if (path == null) return fallback();
    return FutureBuilder<Uint8List?>(
      future: _resolvePhoto(ref, path),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return fallback();
        return ClipRRect(
          borderRadius: borderRadius,
          child: Image.memory(
            bytes,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            cacheWidth: (MediaQuery.sizeOf(context).width *
                    MediaQuery.devicePixelRatioOf(context))
                .round()
                .clamp(1, 1440),
            gaplessPlayback: true,
          ),
        );
      },
    );
  }
}

/// Circular avatar variant for the detail card and edit form.
class PetPhotoAvatar extends ConsumerWidget {
  const PetPhotoAvatar({
    super.key,
    required this.photoPath,
    required this.fallbackSpecies,
    this.radius = 30,
  });

  final String? photoPath;
  final String fallbackSpecies;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallback = Text(
      _speciesEmoji(fallbackSpecies),
      style: TextStyle(fontSize: radius * 0.85),
    );
    final path = photoPath;
    final content = path == null
        ? fallback
        : FutureBuilder<Uint8List?>(
            future: _resolvePhoto(ref, path),
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              if (bytes == null) return fallback;
              return ClipOval(
                child: Image.memory(
                  bytes,
                  width: radius * 2,
                  height: radius * 2,
                  fit: BoxFit.cover,
                  cacheWidth:
                      (radius * 2 * MediaQuery.devicePixelRatioOf(context))
                          .round(),
                  gaplessPlayback: true,
                ),
              );
            },
          );
    return CircleAvatar(
      radius: radius,
      backgroundColor: context.appColors.surfacePeach,
      child: content,
    );
  }
}
