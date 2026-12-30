import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/edit_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/widgets/pet_photo.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/records/presentation/widgets/vaccination_list.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';

/// Full-screen pet profile pushed from the Profile tab. Hides the bottom
/// tab bar (top-level route), offers Edit in the app bar, and switches
/// between Overview and the pet's Medical & Vaccines records inline.
class PetDetailScreen extends ConsumerStatefulWidget {
  const PetDetailScreen({super.key, required this.petId, this.initialPet});

  final String petId;
  final Pet? initialPet;

  static const path = '/profile/pet';

  static String locationFor(String petId) => '$path/$petId';

  @override
  ConsumerState<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends ConsumerState<PetDetailScreen> {
  int _tab = 0;
  bool _popRequested = false;

  void _requestPop([int attempt = 0]) {
    if (_popRequested || !mounted) return;
    final isCurrent = ModalRoute.of(context)?.isCurrent == true;
    if (isCurrent && context.canPop()) {
      _popRequested = true;
      context.pop();
    } else if (!isCurrent && attempt < 20) {
      Future<void>.delayed(const Duration(milliseconds: 80), () {
        _requestPop(attempt + 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final petId = widget.petId;
    ref.listen(petsListProvider, (previous, next) {
      final pets = next.value;
      if (pets != null && !pets.any((p) => p.id == petId)) {
        _requestPop();
      }
    });
    final petsAsync = ref.watch(petsListProvider);
    final list = petsAsync.value;
    final pet = list != null
        ? list.where((p) => p.id == petId).firstOrNull
        : widget.initialPet;

    if (pet == null) {
      if (!petsAsync.hasValue && widget.initialPet == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Pet Details')),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Pet Details')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('This pet is no longer available.', style: text.bodyLarge),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/profile');
                  }
                },
                child: const Text('Back to pets'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Pet Details')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(petsListProvider);
          await ref.read(recordsControllerProvider.notifier).refresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [context.appColors.tertiary, context.appColors.surfacePeach],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(AppRadii.panel),
              ),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        // surfaceContainerLowest = white in light, dark plum
                        // in dark — a readable pill on the gradient in both.
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.pets,
                            color: context.appColors.primary,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${pet.species} Companion',
                            style: text.labelMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PetPhotoAvatar(
                    photoPath: pet.photoPath,
                    fallbackSpecies: pet.species,
                    radius: 50,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    pet.name,
                    style: text.headlineLarge?.copyWith(
                      fontSize: 24,
                      height: 32 / 24,
                    ),
                  ),
                  if (pet.breed?.isNotEmpty == true)
                    Text(
                      pet.breed!,
                      style: text.bodyMedium?.copyWith(
                        color: context.appColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size(48, 46),
                  backgroundColor: context.appColors.surfacePeach,
                  foregroundColor: context.appColors.onSurface,
                  selectedBackgroundColor: context.appColors.primaryStrong,
                  selectedForegroundColor:
                      Theme.of(context).colorScheme.onPrimary,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                ),
                segments: const [
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.pets, size: 18),
                    label: Text('Overview'),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.vaccines_outlined, size: 18),
                    label: Text('Medical & Vaccines'),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (selection) =>
                    setState(() => _tab = selection.first),
              ),
            ),
            const SizedBox(height: 16),
            if (_tab == 0) ...[
              Row(
                children: [
                  Expanded(
                    child: _VitalPill(
                      icon: Icons.cake,
                      iconColor: context.appColors.secondary,
                      label: 'Age',
                      value: pet.formattedAge,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _VitalPill(
                      icon: switch (pet.gender.toLowerCase()) {
                        'female' => Icons.female,
                        'male' => Icons.male,
                        _ => Icons.help_outline,
                      },
                      iconColor: context.appColors.primary,
                      label: 'Gender',
                      value: pet.gender,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text('Pet Information', style: text.headlineSmall),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final deleted = await context.push<bool>(
                        EditPetScreen.path,
                        extra: pet,
                      );
                      if (deleted == true) _requestPop();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.cruelty_free,
                label: 'Species',
                value: pet.species,
              ),
              const SizedBox(height: 8),
              _InfoRow(
                icon: Icons.category,
                label: 'Breed',
                value: pet.breed ?? 'Unknown',
              ),
              const SizedBox(height: 8),
              _InfoRow(
                icon: Icons.calendar_today,
                label: 'Date of Birth',
                value: pet.dob != null
                    ? '${pet.dob!.day.toString().padLeft(2, '0')}/${pet.dob!.month.toString().padLeft(2, '0')}/${pet.dob!.year}'
                    : 'Not specified',
              ),
              if (pet.notes?.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.appColors.surfacePeach,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.notes,
                            size: 16,
                            color: context.appColors.secondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Care & Medical Notes',
                            style: text.labelMedium?.copyWith(
                              color: context.appColors.secondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(pet.notes!, style: text.bodyMedium),
                    ],
                  ),
                ),
              ],
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Vaccination Records',
                      style: text.headlineSmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        context.push(VaccinationFormScreen.path, extra: pet.id),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add record'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              VaccinationCards(petId: pet.id),
            ],
          ],
        ),
      ),
    );
  }
}

class _VitalPill extends StatelessWidget {
  const _VitalPill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: context.appColors.surfacePeach,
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
                style: text.bodySmall?.copyWith(color: context.appColors.outline),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(value, style: text.titleMedium),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.appColors.surfacePeach.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: context.appColors.outline),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: text.bodyMedium)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
