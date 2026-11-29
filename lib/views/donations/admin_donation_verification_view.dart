import 'package:flutter/material.dart';

import '../../controllers/donation_controller.dart';
import '../../models/admin_user_model.dart';
import '../../models/care_index_model.dart';
import '../../models/donation_campaign_model.dart';
import '../../models/donation_model.dart';

class AdminDonationVerificationView extends StatelessWidget {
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
    final theme = Theme.of(context);

    return StreamBuilder<List<DonationCampaign>>(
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
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Donation Campaigns (${displayCampaigns.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (displayCampaigns.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No ongoing campaigns with pending proofs.'),
                    ),
                  )
                else
                  ...displayCampaigns.map((campaign) {
                    final items = byCampaignId[campaign.id] ?? const [];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ExpansionTile(
                        initiallyExpanded: items.isNotEmpty,
                        title: Text(
                          campaign.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '₱${campaign.currentAmount.toStringAsFixed(0)} / ₱${campaign.targetAmount.toStringAsFixed(0)} • ${items.length} pending',
                        ),
                        children: items.isEmpty
                            ? const [
                                Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    'No pending proofs for this campaign.',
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
                    );
                  }),

                const SizedBox(height: 16),
                Text(
                  'Voluntary Donations (${voluntaryPending.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: voluntaryPending.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No pending voluntary donations.'),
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
    );
  }
}

class _PendingDonationTile extends StatelessWidget {
  final DonationRecord donation;
  final VoidCallback onTap;

  const _PendingDonationTile({required this.donation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          donation.receiptImageUrl,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.receipt_long),
        ),
      ),
      title: Text(
        '₱${donation.claimedAmount.toStringAsFixed(2)} via ${donation.platformName}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        '${donation.donorName} (${donation.donorEmail})'
        '${donation.referenceNumber != null ? '\nRef: ${donation.referenceNumber}' : ''}',
      ),
      isThreeLine: donation.referenceNumber != null,
      trailing: FilledButton.tonal(
        onPressed: onTap,
        child: const Text('Verify'),
      ),
      onTap: onTap,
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

  Future<void> _handleOutcome(DonationReviewOutcome outcome) async {
    double? corrected;
    if (outcome == DonationReviewOutcome.incorrectAmount) {
      corrected = double.tryParse(_adjustedAmountController.text.trim());
      if (corrected == null || corrected <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter the valid actual amount first.')),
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
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = widget.donation;

    return AlertDialog(
      title: const Text('Verify Donation Proof'),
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
              Text('Donor: ${d.donorName} (${d.donorEmail})'),
              Text('Platform: ${d.platformName} (${d.accountNumber})'),
              Text(
                'Claimed Amount: ₱${d.claimedAmount.toStringAsFixed(2)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (d.referenceNumber != null)
                Text('Reference No.: ${d.referenceNumber}'),
              const SizedBox(height: 12),

              if (_showAdjustedInput) ...[
                TextField(
                  controller: _adjustedAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Actual Received Amount (PHP)',
                    prefixText: '₱ ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Audit Note (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // 1. Donation Verified (+25 pts)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submitting
                      ? null
                      : () => _handleOutcome(DonationReviewOutcome.verified),
                  icon: const Icon(Icons.verified),
                  label: const Text(
                    'Donation Verified (+${CareIndex.shiftCompleted} pts)',
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 2. Donated but Incorrect Amount
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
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
                  icon: const Icon(Icons.edit_note),
                  label: Text(
                    _showAdjustedInput
                        ? 'Confirm Corrected Amount (+${CareIndex.shiftCompleted} pts)'
                        : 'Donated, Incorrect Amount',
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 3. False Donation (-20 pts)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: _submitting
                      ? null
                      : () =>
                            _handleOutcome(DonationReviewOutcome.falseDonation),
                  icon: const Icon(Icons.gpp_bad_outlined),
                  label: const Text(
                    'False Donation (-${CareIndex.invalidProofPenalty} pts)',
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
