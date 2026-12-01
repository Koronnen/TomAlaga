import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/map_controller.dart';
import '../../models/map_pin_model.dart';
import '../../models/pet_model.dart';
import '../../models/sighting_model.dart';
import '../../views/auth/login_view.dart';
import '../../models/sighting_model.dart';
import 'campus_map_canvas.dart';
import 'campus_map_picker.dart';
import 'log_sighting_sheet.dart';

class CampusMapView extends StatefulWidget {
  const CampusMapView({super.key});

  @override
  State<CampusMapView> createState() => _CampusMapViewState();
}

class _CampusMapViewState extends State<CampusMapView> {
  static const Color _yellow = Color(0xFFFEC00F);
  static const Color _black = Color(0xFF18181B);
  static const Color _danger = Color.fromARGB(255, 113, 3, 3);
  static const Color _surface = Color(0xFFFAF8F2);
  static const Color _trackBg = Color(0xFFF5F1E8);
  static const Color _cardBorder = Color(0xFFDCD6C8);

  final MapController _controller = MapController();

  @override
  void initState() {
    super.initState();
    _controller.startListening();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: _black,
        content: Text(
          text,
          style: GoogleFonts.inter(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  ButtonStyle _buttonStyle({
    Color backgroundColor = Colors.white,
    Color foregroundColor = _black,
    bool hasBorder = false,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: 0,
      shadowColor: Colors.transparent,
      padding: padding,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50),
        side: hasBorder
            ? const BorderSide(color: _black, width: 1)
            : BorderSide.none,
      ),
      textStyle: GoogleFonts.inter(
        fontSize: 13.5,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  InputDecoration _inputDecoration({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.inter(
        color: _black,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: GoogleFonts.inter(color: Colors.black54, fontSize: 12),
      filled: true,
      fillColor: _trackBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _cardBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _black, width: 1.5),
      ),
    );
  }

  Future<void> _openSaveBowlDialog(double normX, double normY) async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _cardBorder, width: 1),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: _yellow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.rice_bowl, color: _black, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Add Feeding Bowl',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: _black,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: _inputDecoration(
                label: 'Station Name',
                hint: 'e.g. Botanical Gate Bowl',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              decoration: _inputDecoration(
                label: 'Notes',
                hint: 'Feeding schedule or food/water status',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: _buttonStyle(
              backgroundColor: _yellow,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            ),
            onPressed: () async {
              final email =
                  FirebaseAuth.instance.currentUser?.email ?? 'volunteer';
              await _controller.addBowlStation(
                x: normX,
                y: normY,
                title: titleCtrl.text,
                notes: notesCtrl.text,
                updatedBy: email,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Bowl'),
          ),
        ],
      ),
    );
  }

  /// Drop Bowl: pick the spot in the full-screen map picker, then save.
  Future<void> _openDropBowl() async {
    final picked = await showCampusMapPickerOverlay(
      context,
      title: 'Drop Feeding Bowl',
      pinType: PinType.bowl,
      pinTitle: 'Feeding Bowl',
      existingPins: _controller.allPins,
      landmarks: _controller.landmarks,
      confirmButtonLabel: 'Confirm Bowl Location',
    );
    if (picked == null || !mounted) return;
    await _openSaveBowlDialog(picked.mapX, picked.mapY);
  }

  /// Quick update: move a cat's pin without writing a sighting record.
  Future<void> _startSightingPinUpdate(PetModel pet, MapPinModel pin) async {
    if (pet.id == null) return;

    final picked = await showCampusMapPickerOverlay(
      context,
      title: 'Update ${pet.name}\'s Sighting',
      pinType: PinType.cat,
      pinTitle: pet.name,
      initialLocation: PickedMapLocation(
        mapX: pin.mapX,
        mapY: pin.mapY,
        zoneId: pin.zoneId,
        zoneName: pin.zoneName,
      ),
      existingPins: _controller.filteredPins
          .where((p) => p.id != pin.id)
          .toList(),
      landmarks: _controller.landmarks,
      confirmButtonLabel: 'Save New Sighting Pin',
    );

    if (picked == null || !mounted) return;

    final nextLocation = picked.nearestLandmark?.name ?? picked.zoneName;
    try {
      await _controller.updatePetSighting(
        petId: pet.id!,
        location: nextLocation,
        mapX: picked.mapX,
        mapY: picked.mapY,
        zoneId: picked.zoneId,
        landmarkId: picked.nearestLandmark?.id ?? '',
      );
      _showMessage('Updated ${pet.name}\'s location to $nextLocation.');
    } catch (e) {
      _showMessage('Failed to update sighting: $e');
    }
  }

  /// Full Log Sighting flow (cat + pin + notes + optional photo).
  Future<void> _openLogSighting({PetModel? initialPet}) async {
    if (_controller.verifiedPets.isEmpty) {
      _showMessage('No verified cats to log a sighting for yet.');
      return;
    }
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) => LogSightingSheet(
        controller: _controller,
        initialPet: initialPet,
      ),
    );
    if (message != null) _showMessage(message);
  }

  void _handlePinTap(MapPinModel pin) {
    if (pin.type == PinType.cat) {
      final pet = _controller.getPetById(pin.linkedPetId);
      if (pet != null) {
        _showPetBottomSheet(pet, pin);
        return;
      }
    }
    _showBowlBottomSheet(pin);
  }

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  void _showPetBottomSheet(PetModel pet, MapPinModel pin) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHandle(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _cardBorder, width: 1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: pet.imageUrl.isNotEmpty
                          ? Image.network(
                              pet.imageUrl,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(
                                width: 80,
                                height: 80,
                                child: Icon(Icons.pets, size: 36),
                              ),
                            )
                          : const SizedBox(
                              width: 80,
                              height: 80,
                              child: Icon(Icons.pets, size: 36),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pet.name,
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _black,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${pet.location} • ${pin.zoneName}',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                        if (pin.needsHealthCheck) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _yellow,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Due for 7-day check-in',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _black,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (pet.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  pet.description,
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _infoBadge('Neutered: ${pet.neutered}'),
                  if (pet.vaccination.isNotEmpty)
                    _infoBadge('Vaccine: ${pet.vaccination}'),
                  if (pet.condition.isNotEmpty)
                    _infoBadge('Condition: ${pet.condition}'),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: _buttonStyle(
                        backgroundColor: _yellow,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 12,
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _openLogSighting(initialPet: pet);
                      },
                      icon: const Icon(Icons.add_location_alt, size: 18),
                      label: const Text('Log Sighting'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: _buttonStyle(
                        backgroundColor: Colors.white,
                        hasBorder: true,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 12,
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _startSightingPinUpdate(pet, pin);
                      },
                      icon: const Icon(Icons.edit_location_alt, size: 18),
                      label: const Text('Update Pin'),
                    ),
                  ),
                ],
              ),
              if (pet.id != null) ...[
                const SizedBox(height: 20),
                const Divider(color: _cardBorder, height: 1),
                const SizedBox(height: 14),
                Text(
                  'Recent Sightings',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _black,
                  ),
                ),
                const SizedBox(height: 8),
                _RecentSightingsList(
                  controller: _controller,
                  petId: pet.id!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _trackBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder, width: 1),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _black,
        ),
      ),
    );
  }

  /// Admin/coordinator flow: confirm -> delete -> floating SnackBar.
  Future<void> _confirmAndDeleteBowl(
    MapPinModel pin,
    BuildContext sheetCtx,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
        title: Text(
          'Delete Bowl Pin?',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            fontSize: 17,
            color: _black,
          ),
        ),
        content: Text(
          'This will permanently remove "${pin.title}" from the campus map. '
          'This action cannot be undone.',
          style: GoogleFonts.inter(fontSize: 13.5, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: _buttonStyle(
              backgroundColor: _danger,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    if (sheetCtx.mounted) Navigator.pop(sheetCtx);

    try {
      await _controller.deleteBowlPin(pin.id);
      _showMessage('Deleted "${pin.title}".');
    } catch (e) {
      _showMessage('Could not delete bowl pin: $e');
    }
  }

  void _showBowlBottomSheet(MapPinModel pin) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => ListenableBuilder(
        listenable: _controller,
        builder: (_, _) {
          // Role-gated: only admins/coordinators ever see the delete button.
          final canDelete =
              pin.type == PinType.bowl && _controller.canDeleteBowlPin;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sheetHandle(),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _yellow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.rice_bowl,
                          color: _black,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          pin.title,
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _black,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${pin.zoneName}${pin.nearestLandmark != null ? ' • Near ${pin.nearestLandmark}' : ''}',
                    style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
                  ),
                  if (pin.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _trackBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _cardBorder, width: 1),
                      ),
                      child: Text(
                        pin.subtitle,
                        style: GoogleFonts.inter(fontSize: 13, color: _black),
                      ),
                    ),
                  ],
                  if (canDelete) ...[
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _danger,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                            side: const BorderSide(color: _danger, width: 1),
                          ),
                          textStyle: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () => _confirmAndDeleteBowl(pin, sheetCtx),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Delete Bowl Pin'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSegmentedSegment(String label, MapLayerFilter filter) {
    final selected = _controller.layerFilter == filter;
    return GestureDetector(
      onTap: () => _controller.setLayerFilter(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _black : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? _yellow : _black,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Filters:',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _black,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: _trackBg,
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(color: _cardBorder, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildSegmentedSegment('Both', MapLayerFilter.all),
                          _buildSegmentedSegment(
                            'Feeding Bowls',
                            MapLayerFilter.bowls,
                          ),
                          _buildSegmentedSegment('Pets', MapLayerFilter.cats),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _black, width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on,
                  size: 18,
                  color: _yellow,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _controller.selectedZoneId,
                      dropdownColor: Colors.white,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: _black,
                      ),
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _black,
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('All Campus Zones'),
                        ),
                        ...MapPinModel.zones.entries.map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) _controller.setZoneFilter(val);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: _surface,
          appBar: AppBar(
            backgroundColor: _black,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 16,
            title: Text(
              'UST Campus Map',
              style: GoogleFonts.inter(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_controller.isLoading)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: LinearProgressIndicator(
                            color: _yellow,
                            backgroundColor: _trackBg,
                          ),
                        ),
                      if (_controller.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            _controller.errorMessage!,
                            style: GoogleFonts.inter(
                              color: const Color.fromARGB(255, 113, 3, 3),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      _buildFilterCard(),
                      const SizedBox(height: 14),
                      AspectRatio(
                        aspectRatio: 1,
                        child: CampusMapCanvas(
                          interactive: true,
                          pins: _controller.filteredPins,
                          landmarks: _controller.landmarks,
                          onPinTap: _handlePinTap,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Pinch to zoom and drag to explore. Tap any cat or bowl '
                        'pin to inspect or update.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: _buttonStyle(
                                backgroundColor: _yellow,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: () => _openLogSighting(),
                              icon: const Icon(Icons.add_location_alt, size: 18),
                              label: const Text('Log Sighting'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: _buttonStyle(
                                backgroundColor: Colors.white,
                                hasBorder: true,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: _openDropBowl,
                              icon: const Icon(Icons.rice_bowl, size: 18),
                              label: const Text('Drop Bowl'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Compact "Recent Sightings" list (latest 5) for one cat.
class _RecentSightingsList extends StatefulWidget {
  final MapController controller;
  final String petId;

  const _RecentSightingsList({required this.controller, required this.petId});

  @override
  State<_RecentSightingsList> createState() => _RecentSightingsListState();
}

class _RecentSightingsListState extends State<_RecentSightingsList> {
  late final Stream<List<SightingModel>> _stream =
      widget.controller.streamRecentSightings(widget.petId, limit: 5);

  String _relativeTime(DateTime? time) {
    if (time == null) return 'just now';
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)}';
  }

  Widget _thumb(SightingModel s) {
    const size = 44.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: size,
        height: size,
        child: s.hasPhoto
            ? Image.network(
                s.photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.visibility, size: 22),
              )
            : const Icon(Icons.visibility, size: 22),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SightingModel>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Could not load recent sightings: ${snapshot.error}',
            style: Theme.of(context).textTheme.bodySmall,
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF111111),
                ),
              ),
            ),
          );
        }
        final sightings = snapshot.data!;
        if (sightings.isEmpty) {
          return const Text('No sightings logged yet.');
        }
        return Column(
          children: sightings.map((s) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: _thumb(s),
              title: Text(
                s.location.isNotEmpty ? s.location : 'Campus',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: const Color(0xFF111111),
                ),
              ),
              subtitle: Text(
                s.notes.isNotEmpty
                    ? '${s.notes}\n${_relativeTime(s.createdAt)}'
                    : _relativeTime(s.createdAt),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: s.notes.isNotEmpty,
            );
          }).toList(),
        );
      },
    );
  }
}
