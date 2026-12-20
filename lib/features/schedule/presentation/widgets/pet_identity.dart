import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/widgets/pet_photo.dart';

/// Tiny circular pet avatar (photo or species emoji) with a white ring,
/// overlapped on the bottom-right of a schedule card's activity icon.
class PetIdentityBadge extends StatelessWidget {
  const PetIdentityBadge({super.key, required this.pet, this.radius = 11});

  final Pet pet;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.appColors.surfaceCard,
        border: Border.all(color: context.appColors.surfaceCard, width: 2),
        boxShadow: context.appColors.shadowCompact,
      ),
      child: ClipOval(
        child: SizedBox(
          width: size - 4,
          height: size - 4,
          child: ColoredBox(
            color: context.appColors.surfacePeach,
            child: PetPhotoImage(
              photoPath: pet.photoPath,
              fallbackSpecies: pet.species,
              emojiSize: radius * 1.15,
            ),
          ),
        ),
      ),
    );
  }
}
