import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../controllers/donation_controller.dart';
import '../../models/donation_campaign_model.dart';
import '../../models/payment_platform_account.dart';
import '../../models/user_model.dart';
import '../donations/donation_sheet.dart';

class CampaignsTabView extends StatelessWidget {
  final AppUser currentUser;
  final DonationController donationController;
  static const Color _surface = Color(0xFFFAF8F2);

  const CampaignsTabView({
    super.key,
    required this.currentUser,
    required this.donationController,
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

    final displayName = currentUser.email.split('@').first;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DonateSheet(
        controller: donationController,
        campaign: campaign,
        availablePlatforms: platforms,
        donorUid: currentUser.uid,
        donorEmail: currentUser.email,
        donorName: displayName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _surface,
      child: StreamBuilder<List<PaymentPlatformAccount>>(
        stream: donationController.watchDefaultAccounts(),
        builder: (context, accountSnap) {
          final defaultAccounts = accountSnap.data ?? const [];

          return StreamBuilder<List<DonationCampaign>>(
            stream: donationController.watchActiveCampaigns(),
            builder: (context, campaignSnap) {
              if (campaignSnap.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load campaigns: ${campaignSnap.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (campaignSnap.connectionState == ConnectionState.waiting &&
                  !campaignSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final campaigns = campaignSnap.data ?? const [];

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  //Voluntary donation selection
                  const Text(
                    'VOLUNTARY DONATIONS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const Text(
                    'Direct campus pet food, bowls & emergency vet support',
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    margin: const EdgeInsets.only(bottom: 20),
                    elevation: 0,
                    color: const Color(0xFFFFFBEB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(
                        color: Color(0xFFF59E0B),
                        width: 1.5,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'GENERAL FUND',
                                  style: TextStyle(
                                    color: Color(0xFFB45309),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              const Text(
                                '25 pts on verify',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Voluntary Campus Pet Support',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Choose GCash, Maya, or bank transfer, send your donation, and upload your receipt screenshot for verification.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: currentUser.canParticipate
                                  ? () => _openDonateSheet(
                                      context,
                                      campaign: null,
                                      defaultAccounts: defaultAccounts,
                                    )
                                  : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF18181B),
                                foregroundColor: const Color(0xFFF59E0B),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.volunteer_activism_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'Donate Voluntarily',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  //Active donation campaigns
                  Text(
                    'ACTIVE DONATION CAMPAIGNS (${campaigns.length})',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const Text(
                    'Targeted medical & supply drives for campus pets',
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 8),

                  if (campaigns.isEmpty)
                    const Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                        side: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No active donation campaigns right now.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      ),
                    )
                  else
                    ...campaigns.map(
                      (campaign) => Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: _CampaignQuestCard(
                            campaign: campaign,
                            canParticipate: currentUser.canParticipate,
                            onDonate: () => _openDonateSheet(
                              context,
                              campaign: campaign,
                              defaultAccounts: defaultAccounts,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _CampaignQuestCard extends StatelessWidget {
  final DonationCampaign campaign;
  final bool canParticipate;
  final VoidCallback onDonate;

  const _CampaignQuestCard({
    required this.campaign,
    required this.canParticipate,
    required this.onDonate,
  });

  @override
  Widget build(BuildContext context) {
    final targetDateStr =
        '${campaign.targetDate.month}/${campaign.targetDate.day}/${campaign.targetDate.year}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Single-pet photo if 1 pet concerned; filler image if multiple/0
          _CampaignHeaderBanner(campaign: campaign),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        campaign.hasSinglePet
                            ? '1 PET CONCERNED'
                            : campaign.concernedPetIds.isEmpty
                            ? 'CAMPUS DRIVE'
                            : '${campaign.concernedPetIds.length} PETS CONCERNED',
                        style: const TextStyle(
                          color: Color(0xFF0D9488),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Target: $targetDateStr',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  campaign.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  campaign.description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 12),

                // Progress bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₱${campaign.currentAmount.toStringAsFixed(0)} raised',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF15803D),
                      ),
                    ),
                    Text(
                      'Goal: ₱${campaign.targetAmount.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: campaign.progress,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFE2E8F0),
                    color: const Color(0xFF16A34A),
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: canParticipate ? onDonate : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF18181B),
                      foregroundColor: const Color(0xFFF59E0B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.favorite_rounded, size: 18),
                    label: const Text(
                      'Donate',
                      style: TextStyle(fontWeight: FontWeight.w700),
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
}

class _CampaignHeaderBanner extends StatelessWidget {
  final DonationCampaign campaign;

  const _CampaignHeaderBanner({required this.campaign});

  Widget _buildImage(String? url, {required bool isSinglePet}) {
    if (url != null && url.isNotEmpty) {
      return SizedBox(
        height: 150,
        width: double.infinity,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallbackBox(isSinglePet),
        ),
      );
    }
    return _fallbackBox(isSinglePet);
  }

  Widget _fallbackBox(bool isSinglePet) {
    return Container(
      height: 120,
      width: double.infinity,
      color: const Color(0xFFF1F5F9),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSinglePet ? Icons.pets_rounded : Icons.groups_rounded,
            size: 36,
            color: const Color(0xFF475569),
          ),
          const SizedBox(height: 4),
          Text(
            isSinglePet ? 'UST Campus Pet' : 'UST Campus Pets Care Drive',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Only load pet photo if exactly 1 pet is concerned; otherwise use filler image
    if (!campaign.hasSinglePet) {
      return _buildImage(campaign.fillerImageUrl, isSinglePet: false);
    }

    if ((campaign.singlePetPhotoUrl ?? '').isNotEmpty) {
      return _buildImage(campaign.singlePetPhotoUrl, isSinglePet: true);
    }

    final petId = campaign.concernedPetIds.first;
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('pets').doc(petId).get(),
      builder: (context, snap) {
        final data = snap.data?.data();
        final resolvedUrl =
            (data?['imageUrl'] ?? data?['photoUrl'] ?? campaign.fillerImageUrl)
                as String?;
        return _buildImage(resolvedUrl, isSinglePet: true);
      },
    );
  }
}
