import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/map_controller.dart';
import '../../models/map_pin_model.dart';
import '../../models/pet_model.dart';
import 'campus_map_picker.dart';

/// Bottom sheet for logging a cat sighting. Pops with a success message
/// (String) when the sighting was saved, or null when dismissed.
class LogSightingSheet extends StatefulWidget {
  final MapController controller;
  final PetModel? initialPet;

  const LogSightingSheet({
    super.key,
    required this.controller,
    this.initialPet,
  });

  @override
  State<LogSightingSheet> createState() => _LogSightingSheetState();
}

class _LogSightingSheetState extends State<LogSightingSheet> {
  final _notesController = TextEditingController();
  final _picker = ImagePicker();

  String? _petId;
  PickedMapLocation? _location;
  Uint8List? _photoBytes;
  String? _photoName;

  bool _submitting = false;
  String? _petError;
  String? _locationError;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    final pet = widget.initialPet;
    if (pet != null && pet.id != null) {
      _petId = pet.id;
      _location = _locationFromPet(pet);
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  /// The cat's last known pin, so the user can confirm or adjust it.
  PickedMapLocation? _locationFromPet(PetModel pet) {
    if (!pet.hasPin) return null;
    final x = pet.mapX!;
    final y = pet.mapY!;

    final (detectedId, detectedName) = MapPinModel.detectZone(x, y);
    final zoneId =
        (pet.zoneId != null && MapPinModel.zones.containsKey(pet.zoneId))
            ? pet.zoneId!
            : detectedId;
    final zoneName = MapPinModel.zones[zoneId] ?? detectedName;

    final landmarks = widget.controller.landmarks;
    CampusLandmark? landmark;
    final landmarkId = pet.landmarkId;
    if (landmarkId != null && landmarkId.isNotEmpty) {
      for (final lm in landmarks) {
        if (lm.id == landmarkId) landmark = lm;
      }
    }
    if (landmark == null) {
      final nearestName = MapPinModel.findNearestLandmark(x, y, landmarks);
      for (final lm in landmarks) {
        if (lm.name == nearestName) landmark = lm;
      }
    }

    return PickedMapLocation(
      mapX: x,
      mapY: y,
      zoneId: zoneId,
      zoneName: zoneName,
      nearestLandmark: landmark,
    );
  }

  void _selectPet(String? id) {
    final pet = widget.controller.getPetById(id);
    setState(() {
      _petId = id;
      _petError = null;
      _location = pet == null ? null : _locationFromPet(pet);
      _locationError = null;
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoName = file.name;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitError = 'Failed to pick photo: $e');
    }
  }

  Future<void> _submit() async {
    final pet = widget.controller.getPetById(_petId);
    final location = _location;

    setState(() {
      _petError = pet == null ? 'Select a cat' : null;
      _locationError = location == null ? 'Pin the sighting location' : null;
      _submitError = null;
    });
    if (pet == null || location == null) return;

    setState(() => _submitting = true);
    try {
      final result = await widget.controller.logPetSighting(
        pet: pet,
        location: location.nearestLandmark?.name ?? location.zoneName,
        mapX: location.mapX,
        mapY: location.mapY,
        zoneId: location.zoneId,
        landmarkId: location.nearestLandmark?.id ?? '',
        notes: _notesController.text,
        photoBytes: _photoBytes,
        photoFileName: _photoName,
      );
      if (!mounted) return;

      var message = 'Sighting logged for ${pet.name}.';
      if (result.pointsAwarded) {
        message += ' +${result.points} Care Index.';
      } else if (result.pointsError != null) {
        message += ' (Care Index points could not be added.)';
      }
      Navigator.of(context).pop(message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = 'Failed to log sighting: $e';
      });
    }
  }

  Widget _petThumb(String url) {
    return ClipOval(
      child: SizedBox(
        width: 28,
        height: 28,
        child: url.isNotEmpty
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.pets, size: 18),
              )
            : const Icon(Icons.pets, size: 18),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pets = widget.controller.verifiedPets;
    final selectedPet = widget.controller.getPetById(_petId);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Log Sighting', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),

            // 1) Select cat
            LayoutBuilder(
              builder: (context, constraints) => DropdownMenu<String>(
                width: constraints.maxWidth,
                menuHeight: 240,
                enabled: !_submitting,
                enableFilter: true,
                requestFocusOnTap: true,
                initialSelection: _petId,
                label: const Text('Cat'),
                errorText: _petError,
                dropdownMenuEntries: pets
                    .map(
                      (p) => DropdownMenuEntry<String>(
                        value: p.id!,
                        label: p.name,
                        leadingIcon: _petThumb(p.imageUrl),
                      ),
                    )
                    .toList(),
                onSelected: _selectPet,
              ),
            ),
            const SizedBox(height: 16),

            // 2) Pin location
            Text('Where did you see them?',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: CampusMapPickerField(
                  value: _location,
                  onChanged: (picked) => setState(() {
                    _location = picked;
                    _locationError = null;
                  }),
                  landmarks: widget.controller.landmarks,
                  existingPins: widget.controller.allPins
                      .where((p) => p.linkedPetId != _petId)
                      .toList(),
                  pinType: PinType.cat,
                  pinTitle: selectedPet?.name ?? 'Sighting',
                  pinImageUrl: selectedPet?.imageUrl,
                  overlayTitle: 'Pin ${selectedPet?.name ?? 'Sighting'}\'s Spot',
                  errorText: _locationError,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 3) Notes and optional photo
            TextField(
              controller: _notesController,
              enabled: !_submitting,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                labelText: 'Notes / Condition',
                hintText: 'e.g. Sleeping near the fountain, looks healthy',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _submitting
                      ? null
                      : () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Choose Photo'),
                ),
                if (!kIsWeb)
                  OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Take Photo'),
                  ),
                if (_photoBytes != null)
                  TextButton(
                    onPressed: _submitting
                        ? null
                        : () => setState(() {
                              _photoBytes = null;
                              _photoName = null;
                            }),
                    child: const Text('Remove Photo'),
                  ),
              ],
            ),
            if (_photoBytes != null) ...[
              const SizedBox(height: 8),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(_photoBytes!, height: 120),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'The cat\'s profile/map photo will be updated to this photo.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],

            if (_submitError != null) ...[
              const SizedBox(height: 12),
              Text(
                _submitError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFEC00F),
                foregroundColor: Colors.black,
                disabledBackgroundColor: Colors.grey.shade300,
                disabledForegroundColor: Colors.black38,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                textStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50),
                  side: const BorderSide(color: Colors.black, width: 1),
                ),
              ),
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Icon(Icons.check, size: 18),
              label: Text(_submitting ? 'Saving...' : 'Save Sighting'),
            ),
          ],
        ),
      ),
    );
  }
}