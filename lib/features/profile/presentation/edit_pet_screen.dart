import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pawpal/core/media/image_compress.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/profile/presentation/widgets/pet_photo.dart';

/// Edit Pet Profile Screen — FR-PET-01..10, FR-FILE-01..06.
class EditPetScreen extends ConsumerStatefulWidget {
  const EditPetScreen({super.key, required this.pet});

  final Pet pet;

  static const path = '/profile/edit';

  @override
  ConsumerState<EditPetScreen> createState() => _EditPetScreenState();
}

class _EditPetScreenState extends ConsumerState<EditPetScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _breedController;
  late TextEditingController _notesController;

  late String _selectedSpecies;
  late String _selectedGender;
  late String _dobType;
  DateTime? _selectedDob;
  int? _estimatedAgeMonths;

  Uint8List? _photoBytes;
  String? _photoMimeType;
  bool _removePhoto = false;

  bool _isSaving = false;
  bool _isDeleting = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.pet.name);
    _breedController = TextEditingController(text: widget.pet.breed ?? '');
    _notesController = TextEditingController(text: widget.pet.notes ?? '');

    _selectedSpecies = widget.pet.species;
    _selectedGender = widget.pet.gender;
    _dobType = widget.pet.dobType;
    _selectedDob = widget.pet.dob;
    _estimatedAgeMonths = widget.pet.estimatedAgeMonths;
  }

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
        _removePhoto = false;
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

  void _showPhotoOptionsSheet() {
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
                'Update Photo for ${widget.pet.name}',
                style: const TextStyle(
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
                subtitle: const Text('Capture a candid moment'),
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
                title: const Text('Upload from Gallery'),
                subtitle: const Text('Pick photo from library'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (widget.pet.photoPath != null || _photoBytes != null)
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFDFDD),
                    child: Icon(Icons.delete, color: AppColors.error),
                  ),
                  title: const Text(
                    'Remove Photo',
                    style: TextStyle(color: AppColors.error),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _photoBytes = null;
                      _removePhoto = true;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final updatedPet = widget.pet.copyWith(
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

    final error = await ref.read(profileControllerProvider.notifier).updatePet(
          updatedPet,
          photoBytes: _photoBytes,
          photoMimeType: _photoMimeType,
          removePhoto: _removePhoto,
        );

    setState(() => _isSaving = false);

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated with love!'),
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

  void _confirmDeletePet() {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Remove ${widget.pet.name}?',
                style: const TextStyle(
                  fontFamily: 'Quicksand',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to remove ${widget.pet.name}\'s profile? '
          'This action will cascade and permanently delete all associated care schedules, '
          'reminders, vaccination records, and uploaded photos (FR-PET-10).\n\n'
          'This action cannot be undone.',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => nav.pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            onPressed: () async {
              nav.pop();
              setState(() => _isDeleting = true);

              final error = await ref
                  .read(profileControllerProvider.notifier)
                  .deletePet(widget.pet.id);

              if (!mounted) return;
              setState(() => _isDeleting = false);

              if (error == null) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('${widget.pet.name}\'s profile was removed.'),
                  ),
                );
                if (mounted) context.pop();
              } else {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(error),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            child: const Text('Delete Profile'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Locally picked bytes take precedence; otherwise the avatar widget
    // resolves the stored path from the private bucket (FR-FILE-06).
    final ImageProvider? imageProvider =
        _photoBytes != null ? MemoryImage(_photoBytes!) : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Pet Profile'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            // Pet Photo Avatar Header
            Center(
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 54,
                        backgroundColor: AppColors.surfacePeach,
                        backgroundImage: imageProvider,
                        child: imageProvider == null
                            ? PetPhotoAvatar(
                                photoPath:
                                    !_removePhoto ? widget.pet.photoPath : null,
                                fallbackSpecies: _selectedSpecies,
                                radius: 54,
                              )
                            : null,
                      ),
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.photo_camera,
                            color: Colors.white,
                            size: 18,
                          ),
                          onPressed: _showPhotoOptionsSheet,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _showPhotoOptionsSheet,
                    icon: const Icon(Icons.edit, size: 16, color: AppColors.primary),
                    label: const Text(
                      'Change Photo',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Form Card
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
                    'Pet Name *',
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
                    'Breed',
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
                      prefixIcon: Icon(Icons.category_outlined, color: AppColors.outline),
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
                  // Date of Birth / Age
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
                            initialDate: _selectedDob ?? DateTime.now(),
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
                      hint: 'Allergies, food routines, personality notes...',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Danger Zone (FR-PET-10 Cascade Deletion)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFDFDD).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Danger Zone',
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Removing a pet profile will cascade and delete all associated schedules, reminders, and records (FR-PET-10).',
                    style: TextStyle(fontSize: 12, color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        shape: const StadiumBorder(),
                      ),
                      icon: _isDeleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: AppColors.error, strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline, size: 20),
                      label: Text(_isDeleting ? 'Deleting...' : 'Remove Pet Profile'),
                      onPressed: _isDeleting || _isSaving ? null : _confirmDeletePet,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Save Button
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
                  _isSaving ? 'Saving...' : 'Save Changes',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: _isSaving || _isDeleting ? null : _saveChanges,
              ),
            ),
            const SizedBox(height: 12),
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
