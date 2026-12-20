import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pawpal/core/media/image_compress.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';

/// Add New Pet Screen — FR-PET-01..06, FR-FILE-01..06.
class AddPetScreen extends ConsumerStatefulWidget {
  const AddPetScreen({super.key});

  static const path = '/profile/add';

  @override
  ConsumerState<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends ConsumerState<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedSpecies = 'Dog'; // Dog, Cat, Other
  String _selectedGender = 'Unknown'; // Male, Female, Unknown — never
  // pre-select a sex; Unknown is a valid DB state (agent testers:
  // "Required 'Gender *' is pre-selected as 'Boy / Male'").
  String _dobType = 'exact'; // exact, estimated, unknown
  DateTime? _selectedDob;
  int? _estimatedAgeMonths;

  Uint8List? _photoBytes;
  String? _photoMimeType;

  bool _isSaving = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source);
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final mimeType = file.mimeType ?? 'image/jpeg';

      ImageCompressor.validate(mimeType: mimeType, sizeBytes: bytes.length);
      final compressed = await ImageCompressor.compressFile(file.path);

      setState(() {
        _photoBytes = compressed;
        _photoMimeType = 'image/jpeg';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('StateError: ', '')),
          backgroundColor: context.appColors.errorStrong,
        ),
      );
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Upload Pet Photo',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: context.appColors.surfacePeach,
                  child: Icon(Icons.camera_alt, color: context.appColors.primary),
                ),
                title: const Text('Take Photo'),
                subtitle: const Text('Capture a moment using camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: context.appColors.surfacePeach,
                  child: Icon(Icons.photo_library, color: context.appColors.secondary),
                ),
                title: const Text('Choose from Gallery'),
                subtitle: const Text('Pick a picture from library'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _savePet() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final pet = Pet(
      id: '',
      ownerId: '',
      name: _nameController.text.trim(),
      species: _selectedSpecies,
      breed: _breedController.text.trim().isEmpty
          ? null
          : _breedController.text.trim(),
      dobType: _dobType,
      dob: _dobType == 'exact' ? _selectedDob : null,
      estimatedAgeMonths: _dobType == 'estimated' ? _estimatedAgeMonths : null,
      gender: _selectedGender,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    final error = await ref.read(profileControllerProvider.notifier).addPet(
          pet,
          photoBytes: _photoBytes,
          photoMimeType: _photoMimeType,
        );

    setState(() => _isSaving = false);

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Welcome to the family, ${pet.name}! 🐾'),
          backgroundColor: context.appColors.successStrong,
        ),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: context.appColors.errorStrong,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Pet'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            // Welcome Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.appColors.surfacePeach,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome your fur baby! 🐾',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Fill in the essentials to start their journey.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: context.appColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Avatar Section
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _showImageSourceSheet,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 54,
                          backgroundColor: context.appColors.surfacePeach,
                          backgroundImage: _photoBytes != null
                              ? MemoryImage(_photoBytes!)
                              : null,
                          child: _photoBytes == null
                              ? Text(
                                  _selectedSpecies == 'Cat' ? '🐱' : '🐶',
                                  style: const TextStyle(fontSize: 48),
                                )
                              : null,
                        ),
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: context.appColors.primary,
                          child: Icon(
                            Icons.photo_camera,
                            color: Theme.of(context).colorScheme.onPrimary,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Upload Pet Photo',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    'Tap camera icon to pick photo',
                    style: TextStyle(fontSize: 12, color: context.appColors.outline),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Required Information Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.appColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadii.panel),
                boxShadow: context.appColors.shadowCompact,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text("Pet's Name *", style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'e.g. Luna, Cooper, Mochi',
                      prefixIcon: Icon(Icons.badge_outlined, color: context.appColors.outline),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Pet name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  // Species
                  Text('Species *', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  // The chips are Expanded to share the row width — that is
                  // only legal in a bounded Row, so this must NOT go in a
                  // horizontal scroll view (unbounded width → crash).
                  Row(
                    children: [
                      _buildSpeciesChip('Dog', '🐶 Dog'),
                      const SizedBox(width: 8),
                      _buildSpeciesChip('Cat', '🐱 Cat'),
                      const SizedBox(width: 8),
                      _buildSpeciesChip('Other', '🐾 Other'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Breed
                  Text('Breed or Mix', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _breedController,
                    decoration: InputDecoration(
                      hintText: 'e.g. Golden Retriever, Mixed',
                      prefixIcon: Icon(Icons.cruelty_free_outlined, color: context.appColors.outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Gender
                  Text('Gender *', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildGenderChip('Male', '♂ Boy / Male'),
                      const SizedBox(width: 8),
                      _buildGenderChip('Female', '♀ Girl / Female'),
                      const SizedBox(width: 8),
                      _buildGenderChip('Unknown', '❓ Unknown'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Date of birth / Age
                  Text('Date of Birth / Age', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Exact Date'),
                          selected: _dobType == 'exact',
                          selectedColor: context.appColors.primaryStrong,
                          labelStyle: TextStyle(
                            color: _dobType == 'exact'
                              ? Theme.of(context).colorScheme.onPrimary
                              : context.appColors.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) => setState(() => _dobType = 'exact'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Estimated Age'),
                          selected: _dobType == 'estimated',
                          selectedColor: context.appColors.primaryStrong,
                          labelStyle: TextStyle(
                            color: _dobType == 'estimated'
                              ? Theme.of(context).colorScheme.onPrimary
                              : context.appColors.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) => setState(() => _dobType = 'estimated'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Unknown'),
                          selected: _dobType == 'unknown',
                          selectedColor: context.appColors.primaryStrong,
                          labelStyle: TextStyle(
                            color: _dobType == 'unknown'
                              ? Theme.of(context).colorScheme.onPrimary
                              : context.appColors.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) => setState(() => _dobType = 'unknown'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_dobType == 'exact')
                    Material(
                      color: context.appColors.surfacePeach,
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        leading: Icon(Icons.calendar_today, color: context.appColors.primary),
                        title: Text(
                          _selectedDob != null
                              ? '${_selectedDob!.day}/${_selectedDob!.month}/${_selectedDob!.year}'
                              : 'Select Date of Birth',
                        ),
                        trailing: const Icon(Icons.arrow_drop_down),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setState(() => _selectedDob = picked);
                          }
                        },
                      ),
                    )
                  else if (_dobType == 'estimated')
                    // Compact dropdown (numbers only) + derived years text:
                    // full 'N months (Ny Ym)' item labels overflowed small
                    // phones at 1.3x text (agent testers: +99px).
                    Row(
                      children: [
                        const Text('Age in months: '),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButton<int>(
                            isExpanded: true,
                            value: _estimatedAgeMonths ?? 12,
                            items: List.generate(
                              120,
                              (index) => DropdownMenuItem(
                                value: index + 1,
                                child: Text('${index + 1}'),
                              ),
                            ),
                            onChanged: (val) {
                              setState(() => _estimatedAgeMonths = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '≈ ${(_estimatedAgeMonths ?? 12) ~/ 12}y '
                          '${(_estimatedAgeMonths ?? 12) % 12}m',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.appColors.outline),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Notes Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.appColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadii.panel),
                boxShadow: context.appColors.shadowCompact,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Care & Medical Notes', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: AppTheme.notesInputDecoration(
                      context,
                      hint: 'Allergies, food preferences, personality '
                          'notes...',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Action Buttons
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.pets),
                label: Text(
                  _isSaving ? 'Saving...' : 'Save & Create Pet Profile',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: _isSaving ? null : _savePet,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: TextButton(
                onPressed: () => context.pop(),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: context.appColors.outline, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeciesChip(String value, String label) {
    final isSelected = _selectedSpecies == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: InkWell(
          onTap: () => setState(() => _selectedSpecies = value),
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: isSelected ? context.appColors.primaryStrong : context.appColors.surfacePeach,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected
                    ? Theme.of(context).colorScheme.onPrimary
                    : context.appColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenderChip(String value, String label) {
    final isSelected = _selectedGender == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: InkWell(
          onTap: () => setState(() => _selectedGender = value),
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: isSelected ? context.appColors.secondary : context.appColors.surfacePeach,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: isSelected
                    ? Theme.of(context).colorScheme.onSecondary
                    : context.appColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
