import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/donation_controller.dart';
import '../../models/donation_campaign_model.dart';
import '../../models/payment_platform_account.dart';

class DonateSheet extends StatefulWidget {
  final DonationController controller;
  final DonationCampaign? campaign; // null for Voluntary Donation
  final List<PaymentPlatformAccount> availablePlatforms;
  final String donorUid;
  final String donorEmail;
  final String donorName;

  const DonateSheet({
    super.key,
    required this.controller,
    required this.campaign,
    required this.availablePlatforms,
    required this.donorUid,
    required this.donorEmail,
    required this.donorName,
  });

  @override
  State<DonateSheet> createState() => _DonateSheetState();
}

class _DonateSheetState extends State<DonateSheet> {
  PaymentPlatformAccount? _selectedPlatform;
  bool _showProofForm = false;

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _refController = TextEditingController();
  XFile? _receiptImage;
  Uint8List? _receiptImageBytes;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _refController.dispose();
    super.dispose();
  }

  Future<void> _pickReceipt() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _receiptImage = picked;
        _receiptImageBytes = bytes;
      });
    }
  }

  Future<void> _submitProof() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPlatform == null) return;
    if (_receiptImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please attach a screenshot of your donation receipt.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final amount = double.parse(_amountController.text.trim());
    final ok = await widget.controller.submitDonationProof(
      donorUid: widget.donorUid,
      donorEmail: widget.donorEmail,
      donorName: widget.donorName,
      campaign: widget.campaign,
      selectedPlatform: _selectedPlatform!,
      claimedAmount: amount,
      referenceNumber: _refController.text,
      receiptFile: _receiptImage!,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Could not submit proof.',
          ),
        ),
      );
      return;
    }

    // Pop the DonateSheet, show 3-second Thank You splash, then return to Homepage
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      PageRouteBuilder<void>(
        opaque: true,
        pageBuilder: (_, __, ___) => const _DonationThankYouSplash(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            Text(
              widget.campaign != null
                  ? 'Donate to ${widget.campaign!.title}'
                  : 'Voluntary Donation',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _showProofForm
                  ? 'Upload your transfer receipt so a coordinator can verify and award your 25 Care Index.'
                  : 'Step 1: Choose a payment platform to reveal its QR code and account number.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            if (widget.availablePlatforms.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No payment channels configured yet.'),
                ),
              )
            else if (!_showProofForm) ...[
              // ===============================================================
              // STEP 1: SELECT PAYMENT PLATFORM -> REVEAL QR & ACCOUNT NUMBER
              // ===============================================================
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.availablePlatforms.map((platform) {
                  final selected = _selectedPlatform?.id == platform.id;
                  return ChoiceChip(
                    label: Text(platform.platformName),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _selectedPlatform = platform);
                    },
                  );
                }).toList(),
              ),

              // QR Code & Account Details ONLY appear once a platform is selected
              if (_selectedPlatform != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withOpacity(0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _selectedPlatform!.platformName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if ((_selectedPlatform!.qrImageUrl ?? '').isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            _selectedPlatform!.qrImageUrl!,
                            height: 190,
                            width: 190,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.qr_code_2, size: 120),
                          ),
                        )
                      else
                        const Icon(Icons.qr_code_2, size: 110),
                      const SizedBox(height: 12),
                      Text(
                        _selectedPlatform!.accountName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SelectableText(
                            _selectedPlatform!.accountNumber,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy account number',
                            icon: const Icon(Icons.copy, size: 18),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: _selectedPlatform!.accountNumber,
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Account number copied!'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => setState(() => _showProofForm = true),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Donation Sent'),
                  ),
                ),
              ],
            ] else ...[
              // ===============================================================
              // STEP 2: DONATION SENT PROOF FORM
              // ===============================================================
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Chip(
                          avatar: const Icon(
                            Icons.account_balance_wallet,
                            size: 16,
                          ),
                          label: Text(_selectedPlatform!.platformName),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () =>
                              setState(() => _showProofForm = false),
                          child: const Text('Change Platform'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount Donated (PHP)',
                        prefixText: '₱ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final parsed = double.tryParse((val ?? '').trim());
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid amount greater than 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _refController,
                      decoration: const InputDecoration(
                        labelText: 'Reference No. (Optional)',
                        hintText: 'Last 4–6 digits of GCash/Bank Ref No.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: _pickReceipt,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        height: 150,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.colorScheme.outline),
                        ),
                        child: _receiptImageBytes != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Image.memory(
                                  _receiptImageBytes!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.upload_file_rounded,
                                    size: 36,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Tap to upload transfer receipt screenshot',
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isSubmitting ? null : _submitProof,
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Send Proof'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DonationThankYouSplash extends StatefulWidget {
  const _DonationThankYouSplash();

  @override
  State<_DonationThankYouSplash> createState() =>
      _DonationThankYouSplashState();
}

class _DonationThankYouSplashState extends State<_DonationThankYouSplash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.primary,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.favorite_rounded,
                size: 84,
                color: theme.colorScheme.onPrimary,
              ),
              const SizedBox(height: 20),
              Text(
                'Salamat, Thomasian!',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your donation proof has been submitted. Once verified by a coordinator, 25 Care Index will be added to your profile.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimary.withOpacity(0.9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
