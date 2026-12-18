import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/records/presentation/widgets/vaccination_list.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';

/// Standalone vaccination history (FR-REC-07..10), reached from notification
/// deep links. Within a pet's detail page, records are shown directly under
/// the Medical & Vaccines tab instead.
class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});

  static const path = '/records';

  @override
  ConsumerState<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends ConsumerState<RecordsScreen> {
  String? _petFilterId;

  @override
  Widget build(BuildContext context) {
    final pets = ref.watch(petsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Vaccination Records')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(VaccinationFormScreen.path),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (pets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('All Pets'),
                        selected: _petFilterId == null,
                        onSelected: (_) => setState(() => _petFilterId = null),
                      ),
                    ),
                    for (final pet in pets)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(pet.name),
                          selected: _petFilterId == pet.id,
                          onSelected: (_) =>
                              setState(() => _petFilterId = pet.id),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: VaccinationList(petId: _petFilterId),
            ),
          ),
        ],
      ),
    );
  }
}
