import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../controllers/pet_detail_controller.dart';
import '../models/map_pin_model.dart';
import '../models/pet_model.dart';

enum _PetDetailSection { reviews, gallery }

class PetDetailView extends StatefulWidget {
  final PetModel pet;
  final VoidCallback onBack;

  const PetDetailView({super.key, required this.pet, required this.onBack});

  @override
  State<PetDetailView> createState() => _PetDetailViewState();
}

class _PetDetailViewState extends State<PetDetailView> {
  static const Map<String, String> _legacyAreaLabels = {
    'area_1': 'Area 1',
    'area_2': 'Area 2',
    'area_3': 'Area 3',
    'area_4': 'Area 4',
    'area_5': 'Area 5',
  };

  final PetDetailController _controller = PetDetailController();
  final TextEditingController _reviewController = TextEditingController();
  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _reviewsStream =
      widget.pet.id == null ? null : _controller.watchReviews(widget.pet.id!);
  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _galleryStream =
      widget.pet.id == null ? null : _controller.watchGallery(widget.pet.id!);

  _PetDetailSection _section = _PetDetailSection.reviews;
  bool _isPostingReview = false;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _postReview() async {
    final petId = widget.pet.id;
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

  String _mapPinText() {
    if (!widget.pet.hasPin) return 'Not pinned yet';
    final zoneId = widget.pet.zoneId;
    final location = zoneId == null
        ? 'Pinned'
        : MapPinModel.zones[zoneId] ??
            _legacyAreaLabels[zoneId] ??
            zoneId;
    return '$location (${widget.pet.mapX!.toStringAsFixed(2)}, '
        '${widget.pet.mapY!.toStringAsFixed(2)})';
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
    final imageUrl = widget.pet.imageUrl.trim();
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
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: imageUrl.isEmpty
                ? Container(
                    height: 230,
                    color: const Color.fromARGB(255, 223, 223, 223),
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
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 230,
                      color: const Color.fromARGB(255, 223, 223, 223),
                      alignment: Alignment.center,
                      child: const Text('Photo could not be loaded'),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          _detailRow('Name', widget.pet.name),
          _detailRow('Description', widget.pet.description),
          _detailRow('Location', widget.pet.location),
          _detailRow('Map Pin', _mapPinText()),
          _detailRow('Neutered', widget.pet.neutered),
          _detailRow('Vaccination', widget.pet.vaccination),
          _detailRow('Condition', widget.pet.condition),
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
              const SizedBox(width: 12),
              Expanded(
                child: _sectionButton(
                  label: 'Gallery',
                  selected: _section == _PetDetailSection.gallery,
                  onPressed: () =>
                      setState(() => _section = _PetDetailSection.gallery),
                ),
              ),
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
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? const Color(0xFFFEC00F) : Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
          side: const BorderSide(color: Colors.black),
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold),
      ),
    );
  }

  String? _formatReviewDate(dynamic value) {
    if (value is! Timestamp) return null;
    final date = value.toDate().toLocal();
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${date.year}-${twoDigits(date.month)}-${twoDigits(date.day)}';
  }

  Widget _reviewCard(Map<String, dynamic> review) {
    final author = (review['authorName'] ?? 'Tomasino').toString();
    final text = (review['text'] ?? '').toString();
    final date = _formatReviewDate(review['createdAt']);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 223, 223, 223),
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

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
                'No reviews yet. Be the first to share about ${widget.pet.name}.',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
              ),
            ),
          );
        }
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => _reviewCard(reviews[index].data()),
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

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
          final data = doc.data();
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
                'No gallery photos yet. Photos are added by authorized staff.',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate((context, index) {
              final data = photos[index].data();
              final imageUrl = (data['imageUrl'] ?? data['url'])
                  .toString()
                  .trim();
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: const Color.fromARGB(255, 223, 223, 223),
                    alignment: Alignment.center,
                    child: const Icon(Icons.broken_image_outlined),
                  ),
                ),
              );
            }, childCount: photos.length),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.9,
            ),
          ),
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
                hintText: 'Write a review about ${widget.pet.name}...',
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
                  backgroundColor: const Color(0xFFFEC00F),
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
    final petId = widget.pet.id;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildPetHeader()),
        if (_section == _PetDetailSection.reviews) ...[
          _buildReviews(petId),
          _buildReviewComposer(petId),
        ] else
          _buildGallery(petId),
      ],
    );
  }
}
