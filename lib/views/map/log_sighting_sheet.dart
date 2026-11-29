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
  static const Color _errorRed = Color.fromARGB(255, 113, 3, 3);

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

  InputDecoration _inputDecoration({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.inter(
        color: Colors.black87,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: GoogleFonts.inter(color: Colors.black54, fontSize: 10),
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black87),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _errorRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _errorRed),
      ),
      counterStyle: GoogleFonts.inter(color: Colors.black54, fontSize: 11),
    );
  }

  InputDecorationTheme _dropdownDecorationTheme() {
    return InputDecorationTheme(
      labelStyle: GoogleFonts.inter(
        color: Colors.black87,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: GoogleFonts.inter(color: Colors.black54, fontSize: 10),
      errorStyle: GoogleFonts.inter(color: _errorRed, fontSize: 12),
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black87),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _errorRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _errorRed),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
      ),
    );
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
        message += ' ${result.points} Care Index.';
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
            Text(
              'Log Sighting',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const Divider(color: Colors.black26, height: 24),

            // 1) Select cat
            _fieldLabel('Cat *'),
            LayoutBuilder(
              builder: (context, constraints) => DropdownMenu<String>(
                width: constraints.maxWidth,
                menuHeight: 240,
                enabled: !_submitting,
                enableFilter: true,
                requestFocusOnTap: true,
                initialSelection: _petId,
                label: const Text('Select a cat'),
                errorText: _petError,
                textStyle: GoogleFonts.inter(
                  color: Colors.black,
                  fontSize: 14,
                ),
                inputDecorationTheme: _dropdownDecorationTheme(),
                menuStyle: MenuStyle(
                  backgroundColor: const WidgetStatePropertyAll(Colors.white),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                ),
                dropdownMenuEntries: pets
                    .map(
                      (p) => DropdownMenuEntry<String>(
                        value: p.id!,
                        label: p.name,
                        leadingIcon: _petThumb(p.imageUrl),
                        style: MenuItemButton.styleFrom(
                          foregroundColor: Colors.black,
                          textStyle: GoogleFonts.inter(fontSize: 14),
                        ),
                      ),
                    )
                    .toList(),
                onSelected: _selectPet,
              ),
            ),
            const SizedBox(height: 18),

            // 2) Pin location
            _fieldLabel('Where did you see them? *'),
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
            const SizedBox(height: 18),

            // 3) Notes and optional photo
            _fieldLabel('Notes / Condition'),
            TextField(
              controller: _notesController,
              enabled: !_submitting,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              keyboardType: TextInputType.multiline,
              style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
              decoration: _inputDecoration(
                label: 'Enter notes or condition',
                hint: 'e.g. Sleeping near the fountain, looks healthy',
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
                  label: Text(
                    'Choose Photo',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (!kIsWeb)
                  OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: Text(
                      'Take Photo',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                if (_photoBytes != null)
                  TextButton(
                    onPressed: _submitting
                        ? null
                        : () => setState(() {
                              _photoBytes = null;
                              _photoName = null;
                            }),
                    child: Text(
                      'Remove Photo',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
            if (_photoBytes != null) ...[
              const SizedBox(height: 8),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(_photoBytes!, height: 120),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'The cat\'s profile/map photo will be updated to this photo.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Colors.black54,
                ),
                textAlign: TextAlign.center,
              ),
            ],

            if (_submitError != null) ...[
              const SizedBox(height: 12),
              Text(
                _submitError!,
                style: GoogleFonts.inter(
                  color: Colors.red.shade800,
                  fontSize: 13,
                ),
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