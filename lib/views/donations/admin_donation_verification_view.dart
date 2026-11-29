import 'package:flutter/material.dart';

import '../../controllers/donation_controller.dart';
import '../../models/admin_user_model.dart';
import '../../models/care_index_model.dart';
import '../../models/donation_campaign_model.dart';
import '../../models/donation_model.dart';

class AdminDonationVerificationView extends StatelessWidget {
  static const Color _surface = Color(0xFFFAF8F2);

  final DonationController controller;
  final AdminUserModel currentStaff;

  const AdminDonationVerificationView({
    super.key,
    required this.controller,
    required this.currentStaff,
  });

  void _openReviewDialog(BuildContext context, DonationRecord donation) {
    showDialog<void>(
      context: context,
      builder: (_) => _DonationReviewDialog(
        controller: controller,
        actor: currentStaff,
        donation: donation,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _surface,
      child: StreamBuilder<List<DonationCampaign>>(
        stream: controller.watchAllCampaigns(),
        builder: (context, campaignSnap) {
          final allCampaigns = campaignSnap.data ?? const [];

          return StreamBuilder<List<DonationRecord>>(
            stream: controller.watchPendingDonations(),
            builder: (context, donationSnap) {
              if (donationSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final pending = donationSnap.data ?? const [];
              final voluntaryPending = pending
                  .where((d) => !d.isCampaign)
                  .toList();

              // Group campaign donations by campaignId
              final Map<String, List<DonationRecord>> byCampaignId = {};
              for (final d in pending.where((d) => d.isCampaign)) {
                byCampaignId.putIfAbsent(d.campaignId!, () => []).add(d);
              }

              // Show ongoing campaigns + any ended campaign that still has unreviewed proofs
              final displayCampaigns = allCampaigns.where((c) {
                final count = byCampaignId[c.id]?.length ?? 0;
                return c.isActive || count > 0;
              }).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                children: [
                  Text(
                    'DONATION CAMPAIGNS (${displayCampaigns.length})',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const Text(
                    'Expand a campaign to verify pending receipt proofs',
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 10),
                  if (displayCampaigns.isEmpty)
                    const Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                        side: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No ongoing campaigns with pending proofs.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      ),
                    )
                  else
                    ...displayCampaigns.map((campaign) {
                      final items = byCampaignId[campaign.id] ?? const [];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        color: Colors.white,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            dividerColor: Colors.transparent,
                          ),
                          child: ExpansionTile(
                            initiallyExpanded: items.isNotEmpty,
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            title: Text(
                              campaign.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                children: [
                                  Text(
                                    '₱${campaign.currentAmount.toStringAsFixed(0)} / ₱${campaign.targetAmount.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: items.isNotEmpty
                                          ? const Color(0xFFFEF3C7)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${items.length} PENDING',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: items.isNotEmpty
                                            ? const Color(0xFF92400E)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            children: items.isEmpty
                                ? const [
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        16,
                                        4,
                                        16,
                                        16,
                                      ),
                                      child: Text(
                                        'No pending proofs for this campaign.',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ]
                                : items
                                      .map(
                                        (d) => _PendingDonationTile(
                                          donation: d,
                                          onTap: () =>
                                              _openReviewDialog(context, d),
                                        ),
                                      )
                                      .toList(),
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 12),
                  Text(
                    'VOLUNTARY DONATIONS (${voluntaryPending.length})',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const Text(
                    'Direct general fund transfers awaiting receipt review',
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: voluntaryPending.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'No pending voluntary donations.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF64748B)),
                            ),
                          )
                        : Column(
                            children: voluntaryPending
                                .map(
                                  (d) => _PendingDonationTile(
                                    donation: d,
                                    onTap: () => _openReviewDialog(context, d),
                                  ),
                                )
                                .toList(),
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

class _PendingDonationTile extends StatelessWidget {
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);

  final DonationRecord donation;
  final VoidCallback onTap;

  const _PendingDonationTile({required this.donation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                donation.receiptImageUrl,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 52,
                  height: 52,
                  color: const Color(0xFFF1F5F9),
                  child: const Icon(
                    Icons.receipt_long,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '₱${donation.claimedAmount.toStringAsFixed(2)} via ${donation.platformName}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${donation.donorName} (${donation.donorEmail})',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                  if (donation.referenceNumber != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Ref: ${donation.referenceNumber}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: _black,
                foregroundColor: _ustGold,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Verify',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonationReviewDialog extends StatefulWidget {
  final DonationController controller;
  final AdminUserModel actor;
  final DonationRecord donation;

  const _DonationReviewDialog({
    required this.controller,
    required this.actor,
    required this.donation,
  });

  @override
  State<_DonationReviewDialog> createState() => _DonationReviewDialogState();
}

class _DonationReviewDialogState extends State<_DonationReviewDialog> {
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);

  final _adjustedAmountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _showAdjustedInput = false;
  bool _submitting = false;

  @override
  void dispose() {
    _adjustedAmountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration({
    required String label,
    String? prefixText,
  }) {
    return InputDecoration(
      labelText: label,
      prefixText: prefixText,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _black, width: 1.5),
      ),
    );
  }

  Future<void> _handleOutcome(DonationReviewOutcome outcome) async {
    double? corrected;
    if (outcome == DonationReviewOutcome.incorrectAmount) {
      corrected = double.tryParse(_adjustedAmountController.text.trim());
      if (corrected == null || corrected <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter the valid actual amount first.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    setState(() => _submitting = true);
    final ok = await widget.controller.reviewDonation(
      actor: widget.actor,
      donation: widget.donation,
      outcome: outcome,
      correctedAmount: corrected,
      note: _noteController.text,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.controller.errorMessage ?? 'Action failed.'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.donation;

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Verify Donation Proof',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Receipt Screenshot Preview
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  d.receiptImageUrl,
                  height: 240,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    height: 120,
                    child: Center(child: Text('Unable to load receipt image')),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Donor: ${d.donorName} (${d.donorEmail})',
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 2),
              Text(
                'Platform: ${d.platformName} (${d.accountNumber})',
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 6),
              Text(
                'Claimed Amount: ₱${d.claimedAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (d.referenceNumber != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Reference No.: ${d.referenceNumber}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              if (_showAdjustedInput) ...[
                TextField(
                  controller: _adjustedAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _inputDecoration(
                    label: 'Actual Received Amount (PHP)',
                    prefixText: '₱ ',
                  ),
                ),
                const SizedBox(height: 10),
              ],

              TextField(
                controller: _noteController,
                decoration: _inputDecoration(label: 'Audit Note (Optional)'),
              ),
              const SizedBox(height: 16),

              // 1. Donation Verified (25 pts)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _submitting
                      ? null
                      : () => _handleOutcome(DonationReviewOutcome.verified),
                  icon: const Icon(Icons.verified, size: 18),
                  label: const Text(
                    'Donation Verified (${CareIndex.shiftCompleted} pts)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 2. Donated but Incorrect Amount
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _black,
                    foregroundColor: _ustGold,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _submitting
                      ? null
                      : () {
                          if (!_showAdjustedInput) {
                            setState(() => _showAdjustedInput = true);
                          } else {
                            _handleOutcome(
                              DonationReviewOutcome.incorrectAmount,
                            );
                          }
                        },
                  icon: const Icon(Icons.edit_note, size: 18),
                  label: Text(
                    _showAdjustedInput
                        ? 'Confirm Corrected Amount (${CareIndex.shiftCompleted} pts)'
                        : 'Donated, Incorrect Amount',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 3. False Donation (-20 pts)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB91C1C),
                    side: const BorderSide(color: Color(0xFFFECACA)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _submitting
                      ? null
                      : () =>
                            _handleOutcome(DonationReviewOutcome.falseDonation),
                  icon: const Icon(Icons.gpp_bad_outlined, size: 18),
                  label: const Text(
                    'False Donation (-${CareIndex.invalidProofPenalty} pts)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}