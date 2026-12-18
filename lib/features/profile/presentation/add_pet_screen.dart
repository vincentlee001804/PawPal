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
          backgroundColor: AppColors.error,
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
              const Text(
                'Upload Pet Photo',
                style: TextStyle(
                  fontFamily: 'Quicksand',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.surfacePeach,
                  child: Icon(Icons.camera_alt, color: AppColors.primary),
                ),
                title: const Text('Take Photo'),
                subtitle: const Text('Capture a moment using camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.surfacePeach,
                  child: Icon(Icons.photo_library, color: AppColors.secondary),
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
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Pet'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            // Welcome Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfacePeach,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome your fur baby! 🐾',
                          style: TextStyle(
                            fontFamily: 'Quicksand',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Fill in the essentials to start their journey.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.secondary,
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
                          backgroundColor: AppColors.surfacePeach,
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
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary,
                          child: Icon(
                            Icons.photo_camera,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Upload Pet Photo',
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const Text(
                    'Tap camera icon to pick photo',
                    style: TextStyle(fontSize: 12, color: AppColors.outline),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Required Information Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x146B3A43),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  const Text(
                    "Pet's Name *",
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Luna, Cooper, Mochi',
                      prefixIcon: Icon(Icons.badge_outlined, color: AppColors.outline),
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
                  const Text(
                    'Species *',
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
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
                  const Text(
                    'Breed or Mix',
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _breedController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Golden Retriever, Mixed',
                      prefixIcon: Icon(Icons.cruelty_free_outlined, color: AppColors.outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Gender
                  const Text(
                    'Gender *',
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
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
                  const Text(
                    'Date of Birth / Age',
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Exact Date'),
                          selected: _dobType == 'exact',
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: _dobType == 'exact' ? Colors.white : AppColors.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) => setState(() => _dobType = 'exact'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Estimated Age'),
                          selected: _dobType == 'estimated',
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: _dobType == 'estimated' ? Colors.white : AppColors.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) => setState(() => _dobType = 'estimated'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Unknown'),
                          selected: _dobType == 'unknown',
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: _dobType == 'unknown' ? Colors.white : AppColors.onSurface,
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
                      color: AppColors.surfacePeach,
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        leading: const Icon(Icons.calendar_today, color: AppColors.primary),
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
                              ?.copyWith(color: AppColors.outline),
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
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x146B3A43),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Care & Medical Notes',
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: AppTheme.notesInputDecoration(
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  elevation: 4,
                ),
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
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.outline, fontSize: 15),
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
      child: InkWell(
        onTap: () => setState(() => _selectedSpecies = value),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.surfacePeach,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: isSelected ? Colors.white : AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenderChip(String value, String label) {
    final isSelected = _selectedGender == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedGender = value),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.secondary : AppColors.surfacePeach,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: isSelected ? Colors.white : AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
