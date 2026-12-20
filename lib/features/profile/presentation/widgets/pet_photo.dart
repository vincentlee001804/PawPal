import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';

/// Shared in-memory cache of photo bytes keyed by storage path. A null
/// entry remembers a failed fetch so we do not hammer the API on every
/// rebuild.
final _petPhotoCache = <String, Uint8List?>{};

Future<Uint8List?> _resolvePhoto(WidgetRef ref, String? path) async {
  if (path == null) return null;
  if (_petPhotoCache.containsKey(path)) return _petPhotoCache[path];
  final bytes = await ref.read(petsRepositoryProvider).downloadPetPhoto(path);
  return _petPhotoCache[path] = bytes;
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
    if (photoPath == null) return fallback();
    return FutureBuilder<Uint8List?>(
      future: _resolvePhoto(ref, photoPath),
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
    Widget child = Text(
      _speciesEmoji(fallbackSpecies),
      style: TextStyle(fontSize: radius * 0.85),
    );
    if (photoPath != null) {
      child = FutureBuilder<Uint8List?>(
        future: _resolvePhoto(ref, photoPath),
        builder: (context, snapshot) {
          final bytes = snapshot.data;
          if (bytes == null) return child;
          return ClipOval(
            child: Image.memory(
              bytes,
              width: radius * 2,
              height: radius * 2,
              fit: BoxFit.cover,
            ),
          );
        },
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: context.appColors.surfacePeach,
      child: child,
    );
  }
}
