import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../controllers/donation_controller.dart';
import '../../models/donation_campaign_model.dart';
import '../../models/payment_platform_account.dart';
import 'donation_sheet.dart';

class HomepageDonationSection extends StatelessWidget {
  final DonationController controller;
  final String currentUserUid;
  final String currentUserEmail;
  final String currentUserName;

  /// Optional map of petId -> photoUrl so single-pet campaigns display that pet's photo.
  final Map<String, String> petPhotoLookup;
  final double horizontalPadding;

  const HomepageDonationSection({
    super.key,
    required this.controller,
    required this.currentUserUid,
    required this.currentUserEmail,
    required this.currentUserName,
    this.petPhotoLookup = const {},
    this.horizontalPadding = 16,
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
    final theme = Theme.of(context);

    return StreamBuilder<List<PaymentPlatformAccount>>(
      stream: controller.watchDefaultAccounts(),
      builder: (context, accountSnap) {
        final defaultAccounts = accountSnap.data ?? const [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Text(
                'Donation Corner',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 1. Active Donation Campaigns Carousel
            StreamBuilder<List<DonationCampaign>>(
              stream: controller.watchActiveCampaigns(),
              builder: (context, campaignSnap) {
                if (campaignSnap.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (campaignSnap.hasError) {
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Text(
                      'Could not load donation campaigns: ${campaignSnap.error}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  );
                }

                final campaigns = campaignSnap.data ?? const [];
                if (campaigns.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No active medical or supply campaigns right now. You can still send a voluntary donation below!',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth =
                        constraints.maxWidth - horizontalPadding * 2;
                    return SizedBox(
                      height: 335,
                      child: ListView.separated(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        scrollDirection: Axis.horizontal,
                        itemCount: campaigns.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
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
              child: Card(
                elevation: 0,
                color: theme.colorScheme.secondaryContainer.withOpacity(0.55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.secondary,
                        foregroundColor: theme.colorScheme.onSecondary,
                        child: const Icon(Icons.volunteer_activism),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Voluntary Campus Pet Fund',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Support daily kibble, bowls & emergency vet care (25 Care Index upon verification).',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () => _openDonateSheet(
                          context,
                          campaign: null,
                          defaultAccounts: defaultAccounts,
                        ),
                        child: const Text('Donate'),
                      ),
                    ],
                  ),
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
      height: 125,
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
    final theme = Theme.of(context);
    final targetDateStr =
        '${campaign.targetDate.month}/${campaign.targetDate.day}/${campaign.targetDate.year}';

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.tertiaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Due $targetDateStr',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onTertiaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    campaign.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  const Spacer(),

                  // Progress Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₱${campaign.currentAmount.toStringAsFixed(0)} raised',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Text(
                        'Goal: ₱${campaign.targetAmount.toStringAsFixed(0)}',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: campaign.progress,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: widget.onDonate,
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
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSinglePet ? Icons.pets : Icons.groups_2_rounded,
              size: 36,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
            const SizedBox(height: 4),
            Text(
              isSinglePet ? 'UST Campus Pet' : 'UST Campus Pets Care Drive',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
