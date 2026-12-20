import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/full_bleed.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/widgets/pet_photo.dart';

/// Horizontal active-pet selector (wireframe: home_pet_daily_activities).
/// Selecting a pet filters the daily timeline; null selects all pets.
class PetSwitcher extends StatelessWidget {
  const PetSwitcher({
    super.key,
    required this.pets,
    required this.selectedPetId,
    required this.onSelect,
  });

  final List<Pet> pets;
  final String? selectedPetId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: 48,
      child: FullBleed(
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            if (pets.length > 1)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _AllPetsChip(
                  selected: selectedPetId == null,
                  onTap: () => onSelect(null),
                ),
              ),
            for (var i = 0; i < pets.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _PetOption(
                  pet: pets[i],
                  accentColor: context.appColors.petAccent(i),
                  selected: selectedPetId == pets[i].id,
                  onTap: () =>
                      onSelect(selectedPetId == pets[i].id ? null : pets[i].id),
                ),
              ),
            if (pets.isEmpty)
              Center(
                child: Text(
                  'Add a pet from the Profile tab to get started.',
                  style: text.bodyMedium?.copyWith(color: context.appColors.outline),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AllPetsChip extends StatelessWidget {
  const _AllPetsChip({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.appColors.primaryStrong : context.appColors.surfaceCard,
      borderRadius: BorderRadius.circular(9999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(
              color: selected ? context.appColors.primaryStrong : context.appColors.tertiary,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.pets,
                size: 18,
                color: selected
                    ? Theme.of(context).colorScheme.onPrimary
                    : context.appColors.secondary,
              ),
              const SizedBox(width: 6),
              Text(
                'All Pets',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected
                      ? Theme.of(context).colorScheme.onPrimary
                      : context.appColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PetOption extends StatelessWidget {
  const _PetOption({
    required this.pet,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final Pet pet;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final showBreed =
        MediaQuery.textScalerOf(context).scale(1) <= 1.15 &&
        pet.breed?.isNotEmpty == true;
    return Material(
      color: selected ? context.appColors.primaryStrong : context.appColors.surfaceCard,
      borderRadius: BorderRadius.circular(9999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9999),
        child: Container(
          padding: const EdgeInsets.fromLTRB(5, 4, 14, 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(
              color: selected ? context.appColors.primaryStrong : context.appColors.tertiary,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: context.appColors.surfacePeach,
                child: ClipOval(
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: PetPhotoImage(
                      photoPath: pet.photoPath,
                      fallbackSpecies: pet.species,
                      emojiSize: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Flexible(
                          child: Text(
                            pet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelLarge?.copyWith(
                              color: selected
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : context.appColors.onSurface,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          key: const Key('home-pet-accent-dot'),
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accentColor,
                            border: selected
                                ? Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimary
                                        .withValues(alpha: 0.7),
                                    width: 1,
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                    if (showBreed)
                      Text(
                        pet.breed!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall?.copyWith(
                          color: selected
                              ? Theme.of(context)
                                  .colorScheme
                                  .onPrimary
                                  .withValues(alpha: 0.8)
                              : context.appColors.outline,
                          height: 1.2,
                        ),
                      ),
                  ],
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.onPrimary,
                  size: 16,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
