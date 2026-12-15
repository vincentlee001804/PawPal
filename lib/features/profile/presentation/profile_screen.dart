import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/add_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/edit_pet_screen.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/records/presentation/records_screen.dart';

/// Pet Profile Management Screen — FR-PET-01..11 & FR-FILE-01..06.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const path = '/profile';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petsAsync = ref.watch(petsListProvider);
    final selectedPet = ref.watch(selectedPetProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.pets, color: AppColors.primary, size: 22),
            SizedBox(width: 8),
            Text('Pet Profile'),
          ],
        ),
        actions: [
          if (AppConfig.hasSupabase)
            IconButton(
              tooltip: 'Log out',
              icon: const Icon(Icons.logout),
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).signOut(),
            ),
        ],
      ),
      body: petsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 12),
              Text(
                'Could not load pets: $err',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.onSurface),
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
            color: AppColors.primary,
            onRefresh: () async => ref.invalidate(petsListProvider),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                _buildFamilyGridSection(context, ref, pets, selectedPet),
                const SizedBox(height: 24),
                if (selectedPet != null) ...[
                  _buildPetDetailCard(context, ref, selectedPet),
                  const SizedBox(height: 24),
                ] else if (pets.isEmpty) ...[
                  _buildEmptyState(context),
                  const SizedBox(height: 24),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFamilyGridSection(
    BuildContext context,
    WidgetRef ref,
    List<Pet> pets,
    Pet? selectedPet,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.pets, color: AppColors.primary, size: 20),
                SizedBox(width: 8),
                Text(
                  'My Furry Family',
                  style: TextStyle(
                    fontFamily: 'Quicksand',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfacePeach,
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Text(
                '${pets.length} Registered',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemCount: pets.length + 1,
          itemBuilder: (context, index) {
            if (index < pets.length) {
              final pet = pets[index];
              final isSelected = selectedPet?.id == pet.id;
              return _buildPetCard(context, ref, pet, isSelected);
            } else {
              return _buildAddPetTile(context);
            }
          },
        ),
      ],
    );
  }

  Widget _buildPetCard(
    BuildContext context,
    WidgetRef ref,
    Pet pet,
    bool isSelected,
  ) {
    return InkWell(
      onTap: () {
        ref.read(selectedPetIdProvider.notifier).select(pet.id);
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  const BoxShadow(
                    color: Color(0x35E57C58),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ]
              : [
                  const BoxShadow(
                    color: Color(0x146B3A43),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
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
                      color: AppColors.surfacePeach,
                      borderRadius: BorderRadius.circular(16),
                      image: pet.photoUrl != null
                          ? DecorationImage(
                              image: NetworkImage(pet.photoUrl!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: pet.photoUrl == null
                        ? Center(
                            child: Text(
                              pet.species.toLowerCase() == 'cat' ? '🐱' : '🐶',
                              style: const TextStyle(fontSize: 40),
                            ),
                          )
                        : null,
                  ),
                  if (isSelected)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.star, color: Colors.white, size: 10),
                            SizedBox(width: 2),
                            Text(
                              'Active',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.white.withValues(alpha: 0.9),
                      child: Icon(
                        pet.gender.toLowerCase() == 'female'
                            ? Icons.female
                            : Icons.male,
                        size: 14,
                        color: AppColors.secondary,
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
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? AppColors.primary : AppColors.onSurface,
                    ),
                  ),
                ),
                Icon(
                  isSelected ? Icons.check_circle : Icons.chevron_right,
                  size: 18,
                  color: isSelected ? AppColors.primary : AppColors.outline,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfacePeach,
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Text(
                pet.formattedAge,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddPetTile(BuildContext context) {
    return InkWell(
      onTap: () => context.push(AddPetScreen.path),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfacePeach.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.tertiary,
            width: 1.5,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.tertiary,
              child: Icon(Icons.add, color: AppColors.secondary, size: 28),
            ),
            SizedBox(height: 8),
            Text(
              'Add Pet 🐾',
              style: TextStyle(
                fontFamily: 'Quicksand',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'New buddy',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetDetailCard(BuildContext context, WidgetRef ref, Pet pet) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(
            color: Color(0x146B3A43),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Banner & Portrait
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.tertiary, AppColors.surfacePeach],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.pets,
                            color: AppColors.primary, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${pet.species} Companion',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 46,
                        backgroundColor: AppColors.surfacePeach,
                        backgroundImage: pet.photoUrl != null
                            ? NetworkImage(pet.photoUrl!)
                            : null,
                        child: pet.photoUrl == null
                            ? Text(
                                pet.species.toLowerCase() == 'cat'
                                    ? '🐱'
                                    : '🐶',
                                style: const TextStyle(fontSize: 42),
                              )
                            : null,
                      ),
                    ),
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primary,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.edit,
                            color: Colors.white, size: 16),
                        onPressed: () =>
                            context.push(EditPetScreen.path, extra: pet),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  pet.name,
                  style: const TextStyle(
                    fontFamily: 'Quicksand',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                ),
                if (pet.breed != null && pet.breed!.isNotEmpty)
                  Text(
                    pet.breed!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Vital Pills (Age & Gender — Weight skipped per FR-PET-07/08)
          Row(
            children: [
              Expanded(
                child: _buildVitalPill(
                  icon: Icons.cake,
                  iconColor: AppColors.secondary,
                  label: 'Age',
                  value: pet.formattedAge,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildVitalPill(
                  icon: pet.gender.toLowerCase() == 'female'
                      ? Icons.female
                      : Icons.male,
                  iconColor: AppColors.primary,
                  label: 'Gender',
                  value: pet.gender,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Attributes List
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Pet Information',
              style: TextStyle(
                fontFamily: 'Quicksand',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.cruelty_free,
            label: 'Species',
            value: pet.species,
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            icon: Icons.category,
            label: 'Breed',
            value: pet.breed ?? 'Unknown',
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            icon: Icons.calendar_today,
            label: 'Date of Birth',
            value: pet.dob != null
                ? '${pet.dob!.day.toString().padLeft(2, '0')}/${pet.dob!.month.toString().padLeft(2, '0')}/${pet.dob!.year}'
                : 'Not specified',
          ),
          if (pet.notes != null && pet.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfacePeach,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.notes, size: 16, color: AppColors.secondary),
                      SizedBox(width: 6),
                      Text(
                        'Care & Medical Notes',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pet.notes!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          // Action Buttons
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                elevation: 4,
              ),
              icon: const Icon(Icons.edit_note, size: 20),
              label: const Text(
                'Edit Pet Information',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () => context.push(EditPetScreen.path, extra: pet),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.badge, size: 20),
              label: const Text(
                'Medical Passport & Records',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () => context.push(RecordsScreen.path),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVitalPill({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surfacePeach,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Quicksand',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfacePeach.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.outline),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          const Text('🐾', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text(
            'No Pets Added Yet',
            style: TextStyle(
              fontFamily: 'Quicksand',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Welcome your fur baby! Fill in their details to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add Your First Pet'),
            onPressed: () => context.push(AddPetScreen.path),
          ),
        ],
      ),
    );
  }
}
