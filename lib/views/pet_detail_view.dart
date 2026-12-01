import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/pet_detail_controller.dart';
import '../controllers/pet_registration_controller.dart';
import '../models/map_pin_model.dart';
import '../models/pet_model.dart';
import '../models/user_model.dart';
import 'pet_registration_view.dart';

enum _PetDetailSection { reviews, gallery }

class PetDetailView extends StatefulWidget {
  final PetModel pet;
  final VoidCallback onBack;
  final Stream<List<PetModel>>? petsStream;
  final bool canManageGallery;

  const PetDetailView({
    super.key,
    required this.pet,
    required this.onBack,
    required this.canManageGallery,
    this.petsStream,
  });

  @override
  State<PetDetailView> createState() => _PetDetailViewState();
}

class _PetDetailViewState extends State<PetDetailView> {
  static const Color _yellow = Color(0xFFFEC00F);
  static const Color _ink = Color(0xFF18181B);
  static const Color _border = Color(0xFFE2E8F0);
  static const double _maxPhotoWidth = 720;

  static const Map<String, Set<String>> _directoryAreaPinIds = {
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

  final PetDetailController _controller = PetDetailController();
  final PetRegistrationController _petController = PetRegistrationController();
  final TextEditingController _reviewController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late PetModel _activePet;
  AppUser? _currentUser;
  Stream<QuerySnapshot>? _reviewsStream;
  Stream<QuerySnapshot>? _galleryStream;
  late final Stream<List<PetModel>> _catalogStream;

  _PetDetailSection _section = _PetDetailSection.reviews;
  String _selectedCatalogFilter = _allAreasFilter;
  bool _isPostingReview = false;
  bool _isAddingGalleryImage = false;
  String? _removingGalleryImageId;
  String? _removingReviewId;

  @override
  void initState() {
    super.initState();
    _activePet = widget.pet;
    _initPetStreams();
    _catalogStream = widget.petsStream ?? _petController.streamPets();
    _loadCurrentUser();
  }

  void _initPetStreams() {
    final petId = _activePet.id;
    _reviewsStream = petId == null ? null : _controller.watchReviews(petId);
    _galleryStream = petId == null ? null : _controller.watchGallery(petId);
  }

  void _selectPet(PetModel pet) {
    setState(() {
      _activePet = pet;
      _section = _PetDetailSection.reviews;
      _reviewController.clear();
      _initPetStreams();
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    _scrollController.dispose();
    _petController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _postReview() async {
    final petId = _activePet.id;
    if (petId == null) {
      _showMessage('This cat cannot receive reviews because it has no ID.');
      return;
    }

    setState(() => _isPostingReview = true);
    try {
      await _controller.postReview(petId: petId, text: _reviewController.text);
      if (!mounted) return;
      _reviewController.clear();
      _showMessage('Review posted.');
    } catch (error) {
      _showMessage('Could not post review: $error');
    } finally {
      if (mounted) setState(() => _isPostingReview = false);
    }
  }

  Future<void> _loadCurrentUser() async {
    try {
      final user = await _petController.fetchCurrentUser();
      if (!mounted) return;
      setState(() => _currentUser = user);
    } catch (_) {
      // Leave the edit trigger hidden if the profile cannot be read.
    }
  }

  /// admin / coordinator / careIndex >= 99. Mirrors canEditPet() in the rules.
  bool get _canEditPet => _currentUser?.canManagePets ?? false;

  Future<void> _openEditPet() async {
    final currentUser = _currentUser;
    if (currentUser == null) return;

    final updated = await Navigator.of(context).push<PetModel>(
      MaterialPageRoute(
        builder: (_) => PetRegistrationView(
          existingPet: _activePet,
          currentUser: currentUser,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() => _activePet = updated);
    _showMessage('Pet updated.');
  }

  Widget _statusBadge(PetModel pet) {
    final active = pet.isActive;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? _ink : _border,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle : Icons.pause_circle_filled,
            size: 14,
            color: active ? _yellow : Colors.black54,
          ),
          const SizedBox(width: 5),
          Text(
            active ? 'Active' : 'Inactive',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: active ? _yellow : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addGalleryImage() async {
    if (!widget.canManageGallery ||
        _isAddingGalleryImage ||
        _removingGalleryImageId != null) {
      return;
    }

    final petId = _activePet.id;
    if (petId == null || petId.isEmpty) {
      _showMessage(
        'This cat cannot receive gallery images because it has no ID.',
      );
      return;
    }

    setState(() => _isAddingGalleryImage = true);
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (image == null) return;

      await _controller.addGalleryImage(
        petId: petId,
        imageBytes: await image.readAsBytes(),
        fileName: image.name,
      );
      _showMessage('Image added to the gallery.');
    } catch (error) {
      _showMessage('Could not add gallery image: $error');
    } finally {
      if (mounted) setState(() => _isAddingGalleryImage = false);
    }
  }

  Future<void> _removeGalleryImage(String petId, String galleryImageId) async {
    if (!widget.canManageGallery ||
        _isAddingGalleryImage ||
        _removingGalleryImageId != null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove gallery photo?'),
        content: const Text(
          'This will permanently delete the photo from this pet’s gallery.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _removingGalleryImageId = galleryImageId);
    try {
      await _controller.removeGalleryImage(
        petId: petId,
        galleryImageId: galleryImageId,
      );
      _showMessage('Gallery photo removed.');
    } catch (error) {
      _showMessage('Could not remove gallery photo: $error');
    } finally {
      if (mounted) setState(() => _removingGalleryImageId = null);
    }
  }

  Future<void> _removeReview(String petId, String reviewId) async {
    if (!widget.canManageGallery || _removingReviewId != null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove review?'),
        content: const Text('This will permanently delete this review.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _removingReviewId = reviewId);
    try {
      await _controller.removeReview(petId: petId, reviewId: reviewId);
      _showMessage('Review removed.');
    } catch (error) {
      _showMessage('Could not remove review: $error');
    } finally {
      if (mounted) setState(() => _removingReviewId = null);
    }
  }

  String _mapPinText() {
    if (!_activePet.hasPin) return 'Not pinned yet';
    final zoneId = _activePet.zoneId;
    final location = zoneId == null
        ? 'Pinned'
        : MapPinModel.zones[zoneId] ?? _legacyAreaLabels[zoneId] ?? zoneId;
    return '$location (${_activePet.mapX!.toStringAsFixed(2)}, '
        '${_activePet.mapY!.toStringAsFixed(2)})';
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 102,
            child: Text(
              '$label:',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not provided' : value,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPetHeader() {
    final imageUrl = _activePet.imageUrl.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              label: Text(
                'Back',
                style: GoogleFonts.inter(
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxPhotoWidth),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: imageUrl.isEmpty
                      ? Container(
                          height: 230,
                          color: Colors.white,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.pets,
                            size: 56,
                            color: Colors.black54,
                          ),
                        )
                      : Image.network(
                          imageUrl,
                          height: 230,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                height: 230,
                                color: Colors.white,
                                alignment: Alignment.center,
                                child: const Text('Photo could not be loaded'),
                              ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statusBadge(_activePet),
              const Spacer(),
              if (_canEditPet)
                ElevatedButton.icon(
                  onPressed: _openEditPet,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _ink,
                    foregroundColor: _yellow,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(
                    'Edit Pet',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _yellow,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _detailRow('Name', _activePet.name),
          _detailRow('Description', _activePet.description),
          _detailRow('Location', _activePet.location),
          _detailRow('Map Pin', _mapPinText()),
          _detailRow('Neutered', _activePet.neutered),
          _detailRow('Vaccination', _activePet.vaccination),
          _detailRow('Condition', _activePet.condition),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _sectionButton(
                  label: 'Reviews',
                  selected: _section == _PetDetailSection.reviews,
                  onPressed: () =>
                      setState(() => _section = _PetDetailSection.reviews),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _sectionButton(
                  label: 'Gallery',
                  selected: _section == _PetDetailSection.gallery,
                  onPressed: () =>
                      setState(() => _section = _PetDetailSection.gallery),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionButton({
    required String label,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    final textColor = selected ? Colors.black : Colors.grey.shade700;

    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: selected
            ? _yellow
            : const Color.fromARGB(255, 223, 223, 223),
        foregroundColor: textColor,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
          side: const BorderSide(color: Colors.black),
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  String? _formatReviewDate(dynamic value) {
    if (value is! Timestamp) return null;
    final date = value.toDate().toLocal();
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${date.year}-${twoDigits(date.month)}-${twoDigits(date.day)}';
  }

  Widget _reviewCard({
    required Map<String, dynamic> review,
    required String petId,
    required String reviewId,
  }) {
    final author = (review['authorName'] ?? 'Tomasino').toString();
    final text = (review['text'] ?? '').toString();
    final date = _formatReviewDate(review['createdAt']);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$author:',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
              if (date != null)
                Text(
                  date,
                  style: GoogleFonts.inter(fontSize: 11, color: Colors.black54),
                ),
              if (widget.canManageGallery)
                IconButton(
                  tooltip: 'Remove review',
                  onPressed: _removingReviewId == null
                      ? () => _removeReview(petId, reviewId)
                      : null,
                  icon: _removingReviewId == reviewId
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline_rounded),
                  visualDensity: VisualDensity.compact,
                  color: Colors.red.shade700,
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            text,
            style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildReviews(String? petId) {
    final reviewsStream = _reviewsStream;
    if (petId == null || reviewsStream == null) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Reviews are unavailable for this cat.'),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: reviewsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Could not load reviews: ${snapshot.error}'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final reviews = snapshot.data?.docs ?? [];
        if (reviews.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No reviews yet. Be the first to share about ${_activePet.name}.',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
              ),
            ),
          );
        }
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => _reviewCard(
              review: reviews[index].data() as Map<String, dynamic>,
              petId: petId,
              reviewId: reviews[index].id,
            ),
            childCount: reviews.length,
          ),
        );
      },
    );
  }

  Widget _buildGallery(String? petId) {
    final galleryStream = _galleryStream;
    if (petId == null || galleryStream == null) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Gallery photos are unavailable for this cat.'),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: galleryStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Could not load gallery: ${snapshot.error}'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final photos = (snapshot.data?.docs ?? []).where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return (data['imageUrl'] ?? data['url'] ?? '')
              .toString()
              .trim()
              .isNotEmpty;
        }).toList();

        if (photos.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No gallery photos yet. Admins can add photos to this gallery.',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate((context, index) {
              final data = photos[index].data() as Map<String, dynamic>;
              final imageUrl = (data['imageUrl'] ?? data['url'])
                  .toString()
                  .trim();
              final galleryImageId = photos[index].id;
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.black),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: const Color.fromARGB(255, 223, 223, 223),
                          alignment: Alignment.center,
                          child: const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                      if (widget.canManageGallery)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: IconButton(
                            tooltip: 'Remove photo',
                            onPressed:
                                _isAddingGalleryImage ||
                                    _removingGalleryImageId != null
                                ? null
                                : () => _removeGalleryImage(
                                    petId,
                                    galleryImageId,
                                  ),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black54,
                              foregroundColor: Colors.white,
                            ),
                            icon: _removingGalleryImageId == galleryImageId
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.delete_outline_rounded),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }, childCount: photos.length),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 360,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.9,
            ),
          ),
        );
      },
    );
  }

  Widget _buildGalleryUploadButton(String? petId) {
    if (!widget.canManageGallery || petId == null) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: _isAddingGalleryImage || _removingGalleryImageId != null
                ? null
                : _addGalleryImage,
            icon: _isAddingGalleryImage
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_photo_alternate_outlined),
            label: Text(
              _isAddingGalleryImage ? 'Adding image...' : 'Add Image',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _yellow,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(50),
                side: const BorderSide(color: Colors.black),
              ),
            ),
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
            !_directoryAreaPinIds.values.any(
              (areaIds) => areaIds.contains(zoneId),
            );
      }
      return _directoryAreaPinIds[_selectedCatalogFilter]?.contains(zoneId) ??
          false;
    }).toList();
  }

  Widget _buildCatalogAreaFilters() {
    final filters = [
      _allAreasFilter,
      ..._directoryAreaPinIds.keys,
      _otherLocationsFilter,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedCatalogFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              showCheckmark: false,
              backgroundColor: Colors.white,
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

  Widget _buildCatalogPetCard(PetModel pet) {
    final isCurrentPet =
        pet.id != null && _activePet.id != null && pet.id == _activePet.id;
    final zoneLabel = pet.zoneId != null
        ? (MapPinModel.zones[pet.zoneId] ??
              _legacyAreaLabels[pet.zoneId] ??
              pet.zoneId!)
        : null;

    return Card(
      color: isCurrentPet ? const Color(0xFFFFF8E1) : Colors.grey.shade100,
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.black, width: isCurrentPet ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _selectPet(pet),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (pet.imageUrl.isNotEmpty)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _maxPhotoWidth),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        pet.imageUrl,
                        height: 220,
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
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (pet.isInactive) ...[
                    _statusBadge(pet),
                    const SizedBox(width: 6),
                  ],
                  if (isCurrentPet)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _yellow,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.black),
                      ),
                      child: Text(
                        'Viewing',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                ],
              ),
              const Divider(color: Colors.black12, height: 18),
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

  Widget _buildCatalog() {
    return StreamBuilder<List<PetModel>>(
      stream: _catalogStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Failed to load cats: ${snapshot.error}'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final pets = snapshot.data!;
        final filteredPets = _filterCatalogPets(pets);

        return SliverList(
          delegate: SliverChildListDelegate([
            _buildCatalogAreaFilters(),
            if (pets.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: Text('No cats registered yet.')),
              )
            else if (filteredPets.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: Text('No cats found in $_selectedCatalogFilter.'),
                ),
              )
            else
              ...filteredPets.map(_buildCatalogPetCard),
            const SizedBox(height: 16),
          ]),
        );
      },
    );
  }

  Widget _buildReviewComposer(String? petId) {
    if (petId == null) return const SliverToBoxAdapter(child: SizedBox());

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _reviewController,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Write a review about ${_activePet.name}...',
                hintStyle: GoogleFonts.inter(fontSize: 12),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.black),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.black),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _isPostingReview ? null : _postReview,
                icon: _isPostingReview
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text(_isPostingReview ? 'Posting...' : 'Post Review'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _yellow,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50),
                    side: const BorderSide(color: Colors.black),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petId = _activePet.id;
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(child: _buildPetHeader()),
        if (_section == _PetDetailSection.reviews) ...[
          _buildReviews(petId),
          _buildReviewComposer(petId),
        ] else ...[
          _buildGalleryUploadButton(petId),
          _buildGallery(petId),
        ],
      ],
    );
  }
}
