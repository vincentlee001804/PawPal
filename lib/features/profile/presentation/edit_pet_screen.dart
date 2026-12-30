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
          backgroundColor: context.appColors.errorStrong,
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
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: context.appColors.surfacePeach,
                  child: Icon(Icons.camera_alt, color: context.appColors.primary),
                ),
                title: const Text('Take Photo'),
                subtitle: const Text('Capture a candid moment'),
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
                title: const Text('Upload from Gallery'),
                subtitle: const Text('Pick photo from library'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (widget.pet.photoPath != null || _photoBytes != null)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: context.appColors.errorContainer,
                    child: Icon(Icons.delete, color: context.appColors.errorStrong),
                  ),
                  title: Text(
                    'Remove Photo',
                    style: TextStyle(color: context.appColors.errorStrong),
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
        SnackBar(
          content: const Text('Profile updated with love!'),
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

  void _confirmDeletePet() {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded,
                color: dialogContext.appColors.errorStrong, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Remove ${widget.pet.name}?',
                style: Theme.of(dialogContext).textTheme.headlineSmall,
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
              backgroundColor: dialogContext.appColors.errorStrong,
              foregroundColor: Colors.white,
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
                if (mounted) context.pop(true);
              } else {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(error),
                    backgroundColor: context.appColors.errorStrong,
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
    final theme = Theme.of(context);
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
                        backgroundColor: context.appColors.surfacePeach,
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
                        backgroundColor: context.appColors.primary,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.photo_camera,
                            color: Theme.of(context).colorScheme.onPrimary,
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
                    icon: Icon(Icons.edit, size: 16, color: context.appColors.primary),
                    label: Text(
                      'Change Photo',
                      style: TextStyle(
                        color: context.appColors.primary,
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
                color: context.appColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadii.panel),
                boxShadow: context.appColors.shadowCompact,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text('Pet Name *', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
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
                  Text('Breed', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _breedController,
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.category_outlined, color: context.appColors.outline),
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
                  // Date of Birth / Age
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
                color: context.appColors.errorContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.appColors.error.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Danger Zone',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(color: context.appColors.errorStrong),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Removing a pet profile will cascade and delete all associated schedules, reminders, and records (FR-PET-10).',
                    style: TextStyle(fontSize: 12, color: context.appColors.onSurface),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.appColors.error,
                        side: BorderSide(color: context.appColors.error),
                        shape: const StadiumBorder(),
                      ),
                      icon: _isDeleting
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: context.appColors.error, strokeWidth: 2),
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
