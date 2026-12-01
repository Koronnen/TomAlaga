import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../controllers/pet_registration_controller.dart';
import '../models/pet_model.dart';
import '../models/user_model.dart';
import 'pet_detail_view.dart';
import '../models/map_pin_model.dart';
import '../utils/campus_map_landmark_constants.dart';
import 'map/campus_map_picker.dart';

class PetRegistrationView extends StatefulWidget {
  /// When provided, the form opens in Edit mode, pre-filled with this pet.
  final PetModel? existingPet;
  final AppUser currentUser;

  const PetRegistrationView({
    super.key,
    this.existingPet,
    required this.currentUser,
  });

  bool get isEditMode => existingPet != null;

  @override
  State<PetRegistrationView> createState() => _PetRegistrationViewState();
}

class _PetRegistrationViewState extends State<PetRegistrationView> {
  static const Color _yellow = Color(0xFFFEC00F);
  static const Color _black = Color(0xFF18181B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _surface = Color(0xFFFAF8F2);
  static const double _maxPhotoWidth = 720;

  static const Map<String, Set<String>> _CatalogAreaPinIds = {
    'Area 1': {'area_1', 'zone_1_nw'},
    'Area 2': {'area_2', 'zone_2_nc'},
    'Area 3': {'area_3', 'zone_3_ne'},
    'Area 4': {'area_4', 'zone_4_sw'},
    'Area 5': {'area_5', 'zone_5_sc'},
  };
  static const Map<String, String> _legacyAreaLabels = {
    'area_1': 'Area 1',
    'area_2': 'Area 2',
    'area_3': 'Area 3',
    'area_4': 'Area 4',
    'area_5': 'Area 5',
  };
  static const String _allAreasFilter = 'All Areas';
  static const String _otherLocationsFilter = 'Other Locations';

  final PetRegistrationController _controller = PetRegistrationController();
  late final Stream<List<PetModel>> _petsStream = _controller.streamPets();
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _vaccinationController = TextEditingController();
  final _conditionController = TextEditingController();

  static const _neuteredOptions = ['Yes', 'No', 'Unknown'];
  final List<CampusLandmark> _landmarks =
      CampusMapLandmarkConstants.ustLandmarks;

  String _neutered = 'Unknown';
  bool _locationWasAutoFilled = true;
  String _selectedCatalogFilter = _allAreasFilter;
  PetModel? _selectedPet;

  PickedMapLocation? _pickedLocation;
  String? _pinError;

  // Edit mode
  String _status = PetModel.statusActive;
  bool _pinChanged = false;
  bool? _canManage; // null while the permission check is loading
  AppUser? _user;

  bool get _hasExistingPhoto =>
      (widget.existingPet?.imageUrl ?? '').trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadPermission(); // gates both Register and Edit (canManagePets)
    final pet = widget.existingPet;
    if (pet == null) return;

    _nameController.text = pet.name;
    _descriptionController.text = pet.description;
    _locationController.text = pet.location;
    _vaccinationController.text = pet.vaccination == 'Unknown'
        ? ''
        : pet.vaccination;
    _conditionController.text = pet.condition;
    _neutered = _neuteredOptions.contains(pet.neutered)
        ? pet.neutered
        : 'Unknown';
    _status = pet.status;
    _locationWasAutoFilled = false;

    if (pet.hasPin) {
      final (detectedId, detectedName) = MapPinModel.detectZone(
        pet.mapX!,
        pet.mapY!,
      );
      final zoneId = (pet.zoneId != null && pet.zoneId!.isNotEmpty)
          ? pet.zoneId!
          : detectedId;
      _pickedLocation = PickedMapLocation(
        mapX: pet.mapX!,
        mapY: pet.mapY!,
        zoneId: zoneId,
        zoneName: MapPinModel.zones[zoneId] ?? detectedName,
      );
    }
  }

  Future<void> _loadPermission() async {
    AppUser? user;
    try {
      user = await _controller.fetchCurrentUser();
    } catch (_) {
      user = null;
    }
    if (!mounted) return;
    setState(() {
      _user = user;
      _canManage = user?.canManagePets ?? false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _vaccinationController.dispose();
    _conditionController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleLocationPicked(PickedMapLocation picked) {
    setState(() {
      _pickedLocation = picked;
      _pinChanged = true;
      _pinError = null;

      if (_locationController.text.trim().isEmpty || _locationWasAutoFilled) {
        _locationController.text =
            picked.nearestLandmark?.name ?? picked.zoneName;
        _locationWasAutoFilled = true;
      }
    });
  }

  Future<bool> _confirmDuplicates(
    List<PetModel> matches, {
    String confirmLabel = 'Register Anyway',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Possible duplicates found'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              const Text('These similar cats are already registered:'),
              const SizedBox(height: 8),
              ...matches.map(
                (pet) => ListTile(
                  title: Text(pet.name),
                  subtitle: Text(
                    'Location: ${pet.location}\n'
                    'Description: ${pet.description}\n',
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _descriptionController.clear();
    _locationController.clear();
    _vaccinationController.clear();
    _conditionController.clear();
    setState(() {
      _neutered = 'Unknown';
      _locationWasAutoFilled = true;
      _pickedLocation = null;
      _pinError = null;
    });
    _controller.clearSelectedImage();
  }

  Future<void> _submit() async {
    if (_canManage != true) {
      _showMessage(PetRegistrationController.notAllowedMessage);
      return;
    }
    final formValid = _formKey.currentState?.validate() ?? false;
    if (_pickedLocation == null) {
      setState(() {
        _pinError = 'Please tap the map to pin where the cat was spotted.';
      });
    }
    if (!formValid || _pickedLocation == null) return;

    final matches = await _controller.checkDuplicates(
      name: _nameController.text,
      location: _locationController.text,
      description: _descriptionController.text,
    );
    if (!mounted) return;

    if (_controller.errorMessage != null) {
      _showMessage(_controller.errorMessage!);
      return;
    }

    if (matches.isNotEmpty) {
      final proceed = await _confirmDuplicates(matches);
      if (!proceed || !mounted) return;
    }

    final success = await _controller.registerPet(
      name: _nameController.text,
      description: _descriptionController.text,
      location: _locationController.text,
      neutered: _neutered,
      vaccination: _vaccinationController.text,
      condition: _conditionController.text,
      mapX: _pickedLocation!.mapX,
      mapY: _pickedLocation!.mapY,
      zoneId: _pickedLocation!.zoneId,
      landmarkId: _pickedLocation!.nearestLandmark?.id,
    );
    if (!mounted) return;

    if (success) {
      _resetForm();
      _showMessage('Cat registered');
    } else {
      _showMessage(_controller.errorMessage ?? 'Registration failed.');
    }
  }

  Future<void> _submitEdit() async {
    final pet = widget.existingPet;
    if (pet == null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Only look for duplicates when the name actually changed.
    final nameChanged =
        _nameController.text.trim().toLowerCase() !=
        pet.name.trim().toLowerCase();
    if (nameChanged) {
      final matches = await _controller.checkDuplicates(
        name: _nameController.text,
        location: _locationController.text,
        description: _descriptionController.text,
        excludeId: pet.id,
      );
      if (!mounted) return;
      if (_controller.errorMessage != null) {
        _showMessage(_controller.errorMessage!);
        return;
      }
      if (matches.isNotEmpty) {
        final proceed = await _confirmDuplicates(
          matches,
          confirmLabel: 'Save Anyway',
        );
        if (!proceed || !mounted) return;
      }
    }

    final picked = _pinChanged ? _pickedLocation : null;
    final updated = await _controller.updatePet(
      pet: pet,
      name: _nameController.text,
      description: _descriptionController.text,
      location: _locationController.text,
      neutered: _neutered,
      vaccination: _vaccinationController.text,
      condition: _conditionController.text,
      status: _status,
      mapX: picked?.mapX,
      mapY: picked?.mapY,
      zoneId: picked?.zoneId,
      landmarkId: picked?.nearestLandmark?.id,
    );
    if (!mounted) return;

    if (updated != null) {
      Navigator.of(context).pop(updated);
    } else {
      _showMessage(_controller.errorMessage ?? 'Could not update pet.');
    }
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color.fromARGB(255, 113, 3, 3)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color.fromARGB(255, 113, 3, 3)),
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

  ButtonStyle _buttonStyle({Color backgroundColor = _black}) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _black),
      ),
    );
  }

  Widget _sectionCard({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const Divider(color: Colors.black26, height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return _sectionCard(
      title: 'Status',
      children: [
        Text(
          'Inactive pets are flagged in the directory and hidden from the '
          'campus map.',
          style: GoogleFonts.inter(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment<String>(
                value: PetModel.statusActive,
                label: Text('Active'),
                icon: Icon(Icons.check_circle_outline, size: 18),
              ),
              ButtonSegment<String>(
                value: PetModel.statusInactive,
                label: Text('Inactive'),
                icon: Icon(Icons.pause_circle_outline, size: 18),
              ),
            ],
            selected: {_status},
            onSelectionChanged: _controller.isLoading
                ? null
                : (selection) => setState(() => _status = selection.first),
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? _black
                    : Colors.white,
              ),
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.selected) ? _yellow : _black,
              ),
              side: const WidgetStatePropertyAll(BorderSide(color: _border)),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              textStyle: WidgetStatePropertyAll(
                GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditScaffold() {
    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        backgroundColor: _black,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Edit Pet',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final canEdit = _canManage;
          if (canEdit == null) {
            return const Center(
              child: CircularProgressIndicator(color: _yellow),
            );
          }
          if (!canEdit) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'You do not have permission to edit pet information.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14, color: Colors.black87),
                ),
              ),
            );
          }
          return _buildRegisterTab();
        },
      ),
    );
  }

  /// Register Pet tab: only admins, coordinators and caregivers with
  /// Care Index >= 100 get the form; everyone else sees a locked message.
  Widget _buildRegisterGate() {
    final canManage = _canManage;
    if (canManage == null) {
      return const Center(child: CircularProgressIndicator(color: _yellow));
    }
    if (canManage) return _buildRegisterTab();

    final careIndex = _user?.careIndex ?? 0;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _sectionCard(
        title: 'Registration locked',
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _black,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.lock_outline, color: _yellow, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Care Index ${AppUser.petEditCareIndexThreshold}+ required',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Registering pets is open to admins, coordinators, and caregivers '
            'with a Care Index of ${AppUser.petEditCareIndexThreshold} or '
            'higher. Your Care Index is $careIndex. Keep completing quests, '
            'shifts, and sightings to unlock it. You can still browse the '
            'Tomasino Pets tab.',
            style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //Upload photo, name, and intro
            _sectionCard(
              title: 'Profile',
              children: [
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 100,
                      width: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _controller.selectedImageBytes != null
                          ? Image.memory(
                              _controller.selectedImageBytes!,
                              fit: BoxFit.cover,
                            )
                          : _hasExistingPhoto
                          ? Image.network(
                              widget.existingPet!.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.black54,
                                ),
                              ),
                            )
                          : Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.photo_outlined,
                                    size: 32,
                                    color: Colors.black54,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'No photo',
                                    style: GoogleFonts.inter(
                                      color: Colors.black54,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: SizedBox(
                        height: 100,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const SizedBox(height: 3),
                            Text(
                              _controller.selectedImageBytes != null
                                  ? 'Selected: ${_controller.selectedImageName ?? ''}'
                                  : _hasExistingPhoto
                                  ? 'Current photo is kept unless you change it'
                                  : 'Add a clear photo of the pet',
                              style: GoogleFonts.inter(
                                color: _controller.selectedImageBytes != null
                                    ? Colors.black87
                                    : Colors.black54,
                                fontSize: 12,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            ElevatedButton.icon(
                              onPressed: _controller.isLoading
                                  ? null
                                  : _controller.pickImage,
                              style: _buttonStyle(),
                              icon: const Icon(
                                Icons.add_a_photo_outlined,
                                size: 18,
                                color: _yellow,
                              ),
                              label: Text(
                                (_controller.selectedImageBytes == null &&
                                        !_hasExistingPhoto)
                                    ? 'Upload Photo'
                                    : 'Change Photo',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _fieldLabel('Name / Nickname *'),
                TextFormField(
                  controller: _nameController,
                  decoration: _inputDecoration(
                    label: "Enter the pet's name",
                    hint: 'e.g. Mingming, Tiger',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Name is required'
                      : null,
                ),
                const SizedBox(height: 15),
                _fieldLabel('Introduction / Description *'),
                TextFormField(
                  controller: _descriptionController,
                  decoration: _inputDecoration(
                    label: 'Describe the animal',
                    hint: 'Appearance, breed, markings, gender, personality, etc.',
                  ),
                  minLines: 3,
                  maxLines: 6,
                  keyboardType: TextInputType.multiline,
                ),
              ],
            ),
            const SizedBox(height: 16),

            //Condition, neuter status, and vaccination
            _sectionCard(
              title: 'Health & Medical Status',
              children: [
                _fieldLabel('Current Condition *'),
                TextFormField(
                  controller: _conditionController,
                  decoration: _inputDecoration(
                    label: 'Enter their condition',
                    hint: 'Warnings: aggressive, pregnant, injured, etc.',
                  ),
                  minLines: 2,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                ),
                const SizedBox(height: 18),
                _fieldLabel('Spayed / Neutered Status'),
                DropdownButtonFormField<String>(
                  value: _neutered,
                  decoration: _inputDecoration(label: 'Neuter Status'),
                  items: _neuteredOptions
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s,
                            style: GoogleFonts.inter(
                              color: Colors.black,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _neutered = v ?? _neutered),
                ),
                const SizedBox(height: 18),
                _fieldLabel('Vaccines / Deworming'),
                TextFormField(
                  controller: _vaccinationController,
                  decoration: _inputDecoration(
                    label: 'Vaccination Status',
                    hint: 'e.g. Anti-rabies, 2025 (leave blank if Unknown)',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (widget.isEditMode) ...[
              _buildStatusCard(),
              const SizedBox(height: 16),
            ],

            //Map location
            _sectionCard(
              title: 'Spotted Location',
              children: [
                CampusMapPickerField(
                  value: _pickedLocation,
                  onChanged: _handleLocationPicked,
                  landmarks: _landmarks,
                  existingPins: const [],
                  pinType: PinType.cat,
                  pinTitle: _nameController.text.trim().isEmpty
                      ? 'New Cat'
                      : _nameController.text.trim(),
                  overlayTitle: 'Pin Cat Location',
                ),
                if (_pinError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _pinError!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: const Color.fromARGB(255, 113, 3, 3)),
                  ),
                ],
                const SizedBox(height: 14),
                _fieldLabel('Location / Specific Spot *'),
                TextFormField(
                  controller: _locationController,
                  decoration: _inputDecoration(
                    label: 'Pin the location/area where it was found',
                    hint:
                        'Auto-filled from map pin; add spot details if needed',
                  ),
                  onChanged: (_) => _locationWasAutoFilled = false,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Location is required'
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Submit
            Center(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: _controller.isLoading
                        ? null
                        : (widget.isEditMode ? _submitEdit : _submit),
                    style: _buttonStyle().copyWith(
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(vertical: 16, horizontal: 36),
                      ),
                    ),
                    child: Text(
                      widget.isEditMode
                          ? 'Save Changes'
                          : 'Submit Registration',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (_controller.isLoading) ...[
                    const SizedBox(height: 16),
                    const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _yellow,
                    ),
                  ],
                  if (_controller.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _controller.errorMessage!,
                      style: GoogleFonts.inter(
                        color: Colors.red.shade800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _labeledInfo(String label, String value) {
    return Text.rich(
      TextSpan(
        style: GoogleFonts.inter(fontSize: 13, color: Colors.black),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }

  Widget _buildPetCard(PetModel pet) {
    final zoneLabel = pet.zoneId != null
        ? (MapPinModel.zones[pet.zoneId] ??
              _legacyAreaLabels[pet.zoneId] ??
              pet.zoneId!)
        : null;

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.black),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedPet = pet),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (pet.imageUrl.isNotEmpty)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _maxPhotoWidth,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        pet.imageUrl,
                        height: 300,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => Text(
                          'Photo could not be loaded',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Text(
                  'No photo',
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.black54),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      pet.name,
                      style: GoogleFonts.inter(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (pet.isInactive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _border,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Inactive',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                ],
              ),
              const Divider(color: Colors.black12, height: 22),
              _labeledInfo('Description', pet.description),
              _labeledInfo('Location', pet.location),
              if (pet.hasPin)
                _labeledInfo(
                  'Map Pin',
                  '${zoneLabel ?? 'Pinned'} '
                      '(${pet.mapX!.toStringAsFixed(2)}, ${pet.mapY!.toStringAsFixed(2)})',
                )
              else
                _labeledInfo('Map Pin', 'Not pinned yet'),
              _labeledInfo('Neutered', pet.neutered),
              _labeledInfo('Vaccination', pet.vaccination),
              _labeledInfo('Condition', pet.condition),
            ],
          ),
        ),
      ),
    );
  }

  String? _zoneIdForPet(PetModel pet) {
    if (!pet.hasPin) return null;
    if (pet.zoneId != null && pet.zoneId!.isNotEmpty) return pet.zoneId;
    return MapPinModel.detectZone(pet.mapX!, pet.mapY!).$1;
  }

  List<PetModel> _filterCatalogPets(List<PetModel> pets) {
    if (_selectedCatalogFilter == _allAreasFilter) return pets;

    return pets.where((pet) {
      final zoneId = _zoneIdForPet(pet);
      if (_selectedCatalogFilter == _otherLocationsFilter) {
        return zoneId == null ||
            !_CatalogAreaPinIds.values.any(
              (areaIds) => areaIds.contains(zoneId),
            );
      }
      return _CatalogAreaPinIds[_selectedCatalogFilter]?.contains(zoneId) ??
          false;
    }).toList();
  }

  Widget _buildCatalogLocationFilters() {
    final filters = [
      _allAreasFilter,
      ..._CatalogAreaPinIds.keys,
      _otherLocationsFilter,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedCatalogFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              showCheckmark: false,
              backgroundColor: Colors.grey.shade50,
              selectedColor: _yellow,
              side: const BorderSide(color: Colors.black),
              labelStyle: GoogleFonts.inter(
                color: Colors.black,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) {
                setState(() => _selectedCatalogFilter = filter);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCatalogTab() {
    if (_selectedPet != null) {
      return PetDetailView(
        pet: _selectedPet!,
        petsStream: _petsStream,
        canManageGallery:
            widget.currentUser.role == 'admin' &&
            !widget.currentUser.isSuspended,
        onBack: () => setState(() => _selectedPet = null),
      );
    }

    return StreamBuilder<List<PetModel>>(
      stream: _petsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Failed to load cats: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final pets = snapshot.data!;
        final filteredPets = _filterCatalogPets(pets);
        return Column(
          children: [
            if (_controller.isLoading) const LinearProgressIndicator(),
            _buildCatalogLocationFilters(),
            Expanded(
              child: pets.isEmpty
                  ? const Center(child: Text('No cats registered yet.'))
                  : filteredPets.isEmpty
                  ? Center(
                      child: Text('No cats found in $_selectedCatalogFilter.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: filteredPets.length,
                      itemBuilder: (context, index) =>
                          _buildPetCard(filteredPets[index]),
                    ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEditMode) return _buildEditScaffold();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: _surface,
        appBar: AppBar(
          backgroundColor: _black,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Campus Pet Registration',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        body: Column(
          children: [
            Material(
              color: Colors.white,
              child: TabBar(
                indicatorColor: _yellow,
                indicatorWeight: 3,
                dividerColor: const Color(
                  0xFFE2E8F0,
                ),
                dividerHeight: 1,
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                labelColor: Colors.black,
                unselectedLabelColor: Colors.black54,
                labelStyle: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                unselectedLabelStyle: GoogleFonts.inter(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
                tabs: const [
                  Tab(text: 'Register Pet'),
                  Tab(text: 'Tomasino Pets'),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => TabBarView(
                  children: [_buildRegisterGate(), _buildCatalogTab()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
