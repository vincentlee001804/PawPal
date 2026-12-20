import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/dashed_border.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';
import 'package:pawpal/core/widgets/pressable_scale.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/add_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/pet_detail_screen.dart';
import 'package:pawpal/features/profile/presentation/widgets/pet_photo.dart';
import 'package:pawpal/features/profile/presentation/widgets/profile_settings_section.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';

/// Pet Profile Management Screen — FR-PET-01..11 & FR-FILE-01..06.
/// Tapping a pet card pushes the full-screen [PetDetailScreen].
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const path = '/profile';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petsAsync = ref.watch(petsListProvider);

    return PawPalScaffold(
      title: 'Profile',
      body: petsAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: context.appColors.primary),
        ),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: context.appColors.error),
              const SizedBox(height: 12),
              Text(
                'Could not load pets: $err',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.appColors.onSurface),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(petsListProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (pets) {
          return RefreshIndicator(
            color: context.appColors.primary,
            onRefresh: () async => ref.invalidate(petsListProvider),
            child: ListView(
              // Bottom room so the last card/buttons clear the bottom
              // navigation bar. Side/top insets come from
              // PawPalScaffold.contentPadding.
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                _buildFamilyGridSection(context, pets),
                if (pets.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildAddPetBar(context),
                ] else ...[
                  const SizedBox(height: 8),
                  _buildEmptyState(context),
                ],
                const SizedBox(height: 28),
                const ProfileSettingsSection(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFamilyGridSection(BuildContext context, List<Pet> pets) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.pets, color: context.appColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'My Furry Family',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.appColors.surfacePeach,
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Text(
                '${pets.length} Registered',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: context.appColors.secondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (pets.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: pets.length,
            itemBuilder: (context, index) => _PetCard(pet: pets[index]),
          ),
      ],
    );
  }

  Widget _buildAddPetBar(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add a new pet',
      child: InkWell(
        onTap: () => context.push(AddPetScreen.path),
        borderRadius: BorderRadius.circular(AppRadii.cardCompact),
        child: DashedBorder(
          color: context.appColors.outlineVariant,
          radius: AppRadii.cardCompact,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: context.appColors.surfaceCard.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(AppRadii.cardCompact),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: context.appColors.surfacePeach,
                  child: Icon(Icons.add, color: context.appColors.secondary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add a new pet',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        'Add another furry friend to your family',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: context.appColors.outline),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: context.appColors.outline),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.appColors.surfaceCard,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          const Text('🐾', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(
            'No Pets Added Yet',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Welcome your fur baby! Fill in their details to get started.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.appColors.outline),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Your First Pet'),
            onPressed: () => context.push(AddPetScreen.path),
          ),
        ],
      ),
    );
  }
}

class _PetCard extends StatelessWidget {
  const _PetCard({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'View ${pet.name}, ${pet.species}, ${pet.formattedAge}',
      child: PressableScale(
        child: InkWell(
          onTap: () =>
              context.push(PetDetailScreen.locationFor(pet.id), extra: pet),
          borderRadius: BorderRadius.circular(AppRadii.panel),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.appColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppRadii.panel),
              boxShadow: context.appColors.shadowCompact,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: context.appColors.surfacePeach,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: PetPhotoImage(
                          photoPath: pet.photoPath,
                          fallbackSpecies: pet.species,
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.white.withValues(alpha: 0.9),
                          child: Icon(
                            switch (pet.gender.toLowerCase()) {
                              'female' => Icons.female,
                              'male' => Icons.male,
                              _ => Icons.help_outline,
                            },
                            size: 14,
                            color: context.appColors.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        pet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: context.appColors.outline,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: context.appColors.surfacePeach,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    pet.formattedAge,
                    style: text.labelSmall?.copyWith(
                      color: context.appColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
