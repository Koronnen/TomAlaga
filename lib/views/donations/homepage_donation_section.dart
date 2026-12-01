import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controllers/donation_controller.dart';
import '../../models/donation_campaign_model.dart';
import '../../models/payment_platform_account.dart';
import 'donation_sheet.dart';

const Color _kYellow = Color(0xFFFEC00F);
const Color _kBlack = Color(0xFF111111);
const Color _kSurface = Color(0xFFFAF8F2);
const double _kMaxCampaignCardWidth = 520;

class HomepageDonationSection extends StatelessWidget {
  final DonationController controller;
  final String currentUserUid;
  final String currentUserEmail;
  final String currentUserName;

  /// Optional map of petId -> photoUrl so single-pet campaigns display that pet's photo.
  final Map<String, String> petPhotoLookup;
  final double horizontalPadding;

  /// Defaults to false since HomeView's section container already renders the header.
  final bool showHeader;

  const HomepageDonationSection({
    super.key,
    required this.controller,
    required this.currentUserUid,
    required this.currentUserEmail,
    required this.currentUserName,
    this.petPhotoLookup = const {},
    this.horizontalPadding = 16,
    this.showHeader = false,
  });

  void _openDonateSheet(
    BuildContext context, {
    DonationCampaign? campaign,
    required List<PaymentPlatformAccount> defaultAccounts,
  }) {
    final platforms = <PaymentPlatformAccount>[];
    if (campaign == null) {
      platforms.addAll(defaultAccounts);
    } else {
      if (campaign.useDefaultAccounts) {
        platforms.addAll(defaultAccounts);
      }
      platforms.addAll(campaign.customAccounts);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      builder: (_) => DonateSheet(
        controller: controller,
        campaign: campaign,
        availablePlatforms: platforms,
        donorUid: currentUserUid,
        donorEmail: currentUserEmail,
        donorName: currentUserName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PaymentPlatformAccount>>(
      stream: controller.watchDefaultAccounts(),
      builder: (context, accountSnap) {
        final defaultAccounts = accountSnap.data ?? const [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeader) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Text(
                  'Donation Corner',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _kBlack,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 1. Active Donation Campaigns Carousel
            StreamBuilder<List<DonationCampaign>>(
              stream: controller.watchActiveCampaigns(),
              builder: (context, campaignSnap) {
                if (campaignSnap.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 220,
                    child: Center(
                      child: CircularProgressIndicator(color: _kYellow),
                    ),
                  );
                }

                if (campaignSnap.hasError) {
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: _kBlack.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        'Could not load donation campaigns: ${campaignSnap.error}',
                        style: GoogleFonts.inter(fontSize: 12, color: _kBlack),
                      ),
                    ),
                  );
                }

                final campaigns = campaignSnap.data ?? const [];
                if (campaigns.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: _kBlack.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        'No active medical or supply campaigns right now. You can still send a voluntary donation below!',
                        style: GoogleFonts.inter(fontSize: 12, color: _kBlack),
                      ),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final availableWidth =
                        constraints.maxWidth - horizontalPadding * 2;
                    // Slightly narrow cards when multiple exist so the next card peeks in
                    final preferredCardWidth = campaigns.length > 1
                        ? availableWidth * 0.9
                        : availableWidth;
                    final cardWidth = preferredCardWidth > _kMaxCampaignCardWidth
                        ? _kMaxCampaignCardWidth
                        : preferredCardWidth;

                    return SizedBox(
                      height: 335,
                      child: ListView.separated(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        scrollDirection: Axis.horizontal,
                        itemCount: campaigns.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final campaign = campaigns[index];
                          return SizedBox(
                            width: cardWidth,
                            child: CampaignCard(
                              campaign: campaign,
                              petPhotoLookup: petPhotoLookup,
                              onDonate: () => _openDonateSheet(
                                context,
                                campaign: campaign,
                                defaultAccounts: defaultAccounts,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 12),

            // 2. Voluntary Donation Banner
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _kSurface,
                  borderRadius: BorderRadius.zero,
                  border: Border.all(color: _kBlack.withValues(alpha: 0.28)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      color: _kYellow,
                      child: const Icon(
                        Icons.volunteer_activism,
                        color: _kBlack,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Voluntary Campus Pet Fund',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _kBlack,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Support daily kibble, bowls & emergency vet care (25 Care Index upon verification).',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: _kBlack,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () => _openDonateSheet(
                        context,
                        campaign: null,
                        defaultAccounts: defaultAccounts,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _kBlack,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                        textStyle: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text('Donate'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class CampaignCard extends StatefulWidget {
  final DonationCampaign campaign;
  final Map<String, String> petPhotoLookup;
  final VoidCallback onDonate;

  const CampaignCard({
    super.key,
    required this.campaign,
    required this.petPhotoLookup,
    required this.onDonate,
  });

  @override
  State<CampaignCard> createState() => _CampaignCardState();
}

class _CampaignCardState extends State<CampaignCard> {
  Future<String?>? _petImageFuture;

  @override
  void initState() {
    super.initState();
    _loadPetImage();
  }

  @override
  void didUpdateWidget(CampaignCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPetId = oldWidget.campaign.hasSinglePet
        ? oldWidget.campaign.concernedPetIds.first
        : null;
    final newPetId = widget.campaign.hasSinglePet
        ? widget.campaign.concernedPetIds.first
        : null;
    if (oldWidget.campaign.id != widget.campaign.id ||
        oldPetId != newPetId ||
        oldWidget.campaign.singlePetPhotoUrl !=
            widget.campaign.singlePetPhotoUrl ||
        oldWidget.petPhotoLookup[oldPetId] != widget.petPhotoLookup[newPetId]) {
      _loadPetImage();
    }
  }

  void _loadPetImage() {
    final campaign = widget.campaign;
    if (!campaign.hasSinglePet ||
        (campaign.singlePetPhotoUrl ?? '').isNotEmpty ||
        (widget.petPhotoLookup[campaign.concernedPetIds.first] ?? '')
            .isNotEmpty) {
      _petImageFuture = null;
      return;
    }

    final petId = campaign.concernedPetIds.first;
    _petImageFuture = FirebaseFirestore.instance
        .collection('pets')
        .doc(petId)
        .get()
        .then((snapshot) {
          final data = snapshot.data();
          final imageUrl = data?['imageUrl'] ?? data?['photoUrl'];
          return imageUrl is String && imageUrl.isNotEmpty ? imageUrl : null;
        });
  }

  Widget _buildImage(String? imageUrl, {required bool isSinglePet}) {
  return SizedBox(
    height: 170,
    width: double.infinity,
    child: imageUrl != null && imageUrl.isNotEmpty
        ? Image.network(
            imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                _FillerPlaceholder(isSinglePet: isSinglePet),
          )
        : _FillerPlaceholder(isSinglePet: isSinglePet),
  );
}

  Widget _buildHeaderImage() {
    final campaign = widget.campaign;
    if (!campaign.hasSinglePet) {
      return _buildImage(campaign.fillerImageUrl, isSinglePet: false);
    }

    final petId = campaign.concernedPetIds.first;
    final imageUrl = widget.petPhotoLookup[petId] ?? campaign.singlePetPhotoUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return _buildImage(imageUrl, isSinglePet: true);
    }

    final future = _petImageFuture;
    if (future == null) {
      return _buildImage(campaign.fillerImageUrl, isSinglePet: true);
    }

    return FutureBuilder<String?>(
      future: future,
      builder: (context, snapshot) => _buildImage(
        snapshot.data ?? campaign.fillerImageUrl,
        isSinglePet: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final campaign = widget.campaign;
    final targetDateStr =
        '${campaign.targetDate.month}/${campaign.targetDate.day}/${campaign.targetDate.year}';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: _kBlack.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pet Image (if 1 pet) or Filler Image (if multiple / 0 pets)
          _buildHeaderImage(),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          campaign.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _kBlack,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Text(
                          'Due $targetDateStr',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _kBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    campaign.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF4A4A4A),
                    ),
                  ),
                  const Spacer(),

                  // Progress Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₱${campaign.currentAmount.toStringAsFixed(0)} raised',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _kBlack,
                        ),
                      ),
                      Text(
                        'Goal: ₱${campaign.targetAmount.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: const Color(0xFF555555),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: campaign.progress,
                    minHeight: 8,
                    color: _kYellow,
                    backgroundColor: _kBlack.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: widget.onDonate,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.grey.shade200,
                        foregroundColor: _kBlack,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                        textStyle: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text('Donate'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FillerPlaceholder extends StatelessWidget {
  final bool isSinglePet;
  const _FillerPlaceholder({required this.isSinglePet});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kSurface,
        border: Border(
          bottom: BorderSide(color: _kBlack.withValues(alpha: 0.16)),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSinglePet ? Icons.pets : Icons.groups_2_rounded,
              size: 34,
              color: _kYellow,
            ),
            const SizedBox(height: 4),
            Text(
              isSinglePet ? 'UST Campus Pet' : 'UST Campus Pets Care Drive',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _kBlack,
              ),
            ),
          ],
        ),
      ),
    );
  }
}