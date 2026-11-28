import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/map_controller.dart';
import '../../models/map_pin_model.dart';
import '../../models/pet_model.dart';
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  ButtonStyle _buttonStyle({
    Color backgroundColor = Colors.white,
    Color foregroundColor = Colors.black,
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: 0,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50),
        side: const BorderSide(color: Colors.black, width: 1),
      ),
      textStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  InputDecoration _inputDecoration({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.inter(
        color: Colors.black87,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: GoogleFonts.inter(color: Colors.black54, fontSize: 12),
      filled: true,
      fillColor: const Color.fromARGB(87, 254, 190, 15),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black54),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black87),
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.black, width: 1),
        ),
        title: Text(
          'Add Feeding Bowl Station',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.black,
          ),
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
              style: GoogleFonts.inter(color: Colors.black87),
            ),
          ),
          ElevatedButton(
            style: _buttonStyle(backgroundColor: const Color(0xFFFEC00F)),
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

  void _showPetBottomSheet(PetModel pet, MapPinModel pin) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: Colors.black, width: 1),
      ),
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black, width: 1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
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
                            color: Colors.black,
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
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEC00F),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.black),
                            ),
                            child: Text(
                              'Due for 7-day check-in',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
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
                        backgroundColor: const Color(0xFFFEC00F),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        //_openLogWellbeingDialog(pet); placeholder daw
                      },
                      icon: const Icon(Icons.favorite_border, size: 18),
                      label: const Text('Log Wellbeing'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: _buttonStyle(backgroundColor: Colors.white),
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
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  _openLogSighting(initialPet: pet);
                },
                icon: const Icon(Icons.add_location_alt),
                label: const Text('Log Sighting'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  _startSightingPinUpdate(pet, pin);
                },
                icon: const Icon(Icons.edit_location_alt),
                label: const Text('Quick Update Pin'),
              ),
              if (pet.id != null) ...[
                const SizedBox(height: 20),
                Text(
                  'Recent Sightings',
                  style: Theme.of(context).textTheme.titleMedium,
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
        color: const Color.fromARGB(255, 223, 223, 223),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
    );
  }

  void _showBowlBottomSheet(MapPinModel pin) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: Colors.black, width: 1),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.rice_bowl, color: Colors.black, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pin.title,
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${pin.zoneName}${pin.nearestLandmark != null ? ' • Near ${pin.nearestLandmark}' : ''}',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
              ),
              if (pin.subtitle.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  pin.subtitle,
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.black),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLayerChip(String label, MapLayerFilter filter) {
    final selected = _controller.layerFilter == filter;
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: const Color(0xFFFEC00F),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50),
        side: const BorderSide(color: Colors.black, width: 1),
      ),
      onSelected: (_) => _controller.setLayerFilter(filter),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isPlacing = _controller.placementMode != PinPlacementMode.none;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: Text("UST Campus Map", style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton(
                  icon: const Icon(Icons.logout),
                  color: const Color(0xFFFEC00F),
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginView()),
                    );
                  },
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFEC00F),
                    foregroundColor: Colors.black,         
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isPlacing) ...[
                FloatingActionButton.extended(
                  heroTag: 'log_sighting_fab',
                  onPressed: () => _openLogSighting(),
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text('Log Sighting'),
                ),
                const SizedBox(height: 12),
              ],
              FloatingActionButton.extended(
                heroTag: 'drop_bowl_fab',
                onPressed: () =>
                    _controller.togglePlacementMode(type: PinType.bowl),
                icon: Icon(isPlacing ? Icons.close : Icons.rice_bowl),
                label: Text(isPlacing ? 'Cancel' : 'Drop Bowl'),
              ),
            ],
          ),
          body: Column(
            children: [
              if (_controller.isLoading)
                const LinearProgressIndicator(color: Color(0xFFFEC00F)),
              if (_controller.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    _controller.errorMessage!,
                    style: GoogleFonts.inter(
                      color: const Color.fromARGB(255, 113, 3, 3),
                      fontSize: 12,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 15),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Filters: ', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
                        Row(
                          children: [
                            _buildLayerChip('Both', MapLayerFilter.all),
                            const SizedBox(width: 6),
                            _buildLayerChip('Feeding Bowls', MapLayerFilter.bowls),
                            const SizedBox(width: 6),
                            _buildLayerChip('Pets', MapLayerFilter.cats),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 223, 223, 223),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black, width: 1),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: _controller.selectedZoneId,
                          dropdownColor: Colors.white,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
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
              const SizedBox(height: 12),
              Expanded(
                child: CampusMapCanvas(
                  pins: _controller.filteredPins,
                  draftPin: _controller.draftPin,
                  placementMode: _controller.placementMode,
                  landmarks: _controller.landmarks,
                  confirmButtonLabel: 'Confirm Bowl Location',
                  onPlacementModeChanged: _controller.setPlacementMode,
                  onDraftChanged: _controller.updateDraftCoordinate,
                  onConfirmedLocation: _openSaveBowlDialog,
                  onPinTap: _handlePinTap,
                ),
              ),
              
            ],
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
                child: CircularProgressIndicator(strokeWidth: 2),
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
              title: Text(s.location.isNotEmpty ? s.location : 'Campus'),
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