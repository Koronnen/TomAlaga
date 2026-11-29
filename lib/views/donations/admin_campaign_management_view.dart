import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/donation_controller.dart';
import '../../models/admin_user_model.dart';
import '../../models/donation_campaign_model.dart';
import '../../models/payment_platform_account.dart';
import 'admin_donation_verification_view.dart';

/// Drop-in tab for AdminConsoleView combining Proof Verification & Campaign Management.
class AdminDonationsTab extends StatefulWidget {
  final DonationController controller;
  final AdminUserModel currentStaff;
  final List<Map<String, dynamic>> availablePets;

  const AdminDonationsTab({
    super.key,
    required this.controller,
    required this.currentStaff,
    this.availablePets = const [],
  });

  @override
  State<AdminDonationsTab> createState() => _AdminDonationsTabState();
}

class _AdminDonationsTabState extends State<AdminDonationsTab> {
  int _subTab = 0; // 0 = Verify Proofs, 1 = Manage Campaigns & Org QRs

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.fact_check_outlined, size: 18),
                  label: Text('Verify Proofs'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.settings_outlined, size: 18),
                  label: Text('Manage Campaigns'),
                ),
              ],
              selected: {_subTab},
              onSelectionChanged: (s) => setState(() => _subTab = s.first),
            ),
          ),
        ),
        Expanded(
          child: _subTab == 0
              ? AdminDonationVerificationView(
                  controller: widget.controller,
                  currentStaff: widget.currentStaff,
                )
              : AdminCampaignManagementView(
                  controller: widget.controller,
                  currentStaff: widget.currentStaff,
                  availablePets: widget.availablePets,
                ),
        ),
      ],
    );
  }
}

class AdminCampaignManagementView extends StatelessWidget {
  final DonationController controller;
  final AdminUserModel currentStaff;
  final List<Map<String, dynamic>> availablePets;

  const AdminCampaignManagementView({
    super.key,
    required this.controller,
    required this.currentStaff,
    this.availablePets = const [],
  });

  void _openCampaignEditor(BuildContext context, DonationCampaign existing) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EditCampaignSheet(
        controller: controller,
        actor: currentStaff,
        existing: existing,
        availablePets: availablePets,
      ),
    );
  }

  void _openDefaultAccountsManager(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _OrgSetAccountsSheet(controller: controller, actor: currentStaff),
    );
  }

  Future<void> _confirmTerminate(
    BuildContext context,
    DonationCampaign campaign,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End Campaign Early?'),
        content: Text(
          'Terminate "${campaign.title}" now? It will be removed from the Quests Campaigns tab immediately, while any unreviewed proofs remain verifiable in Verify Proofs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Terminate'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.terminateCampaign(
        actor: currentStaff,
        campaignId: campaign.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        // Org Set QR Codes & Account Numbers Configuration Button
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openDefaultAccountsManager(context),
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Manage Org Set QR Codes & Account Numbers'),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<DonationCampaign>>(
            stream: controller.watchAllCampaigns(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final campaigns = snapshot.data ?? const [];
              if (campaigns.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No campaigns yet. Coordinators and admins can create campaigns from the Quests tab.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: campaigns.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final c = campaigns[index];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(c.status.toUpperCase()),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            c.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(value: c.progress),
                          const SizedBox(height: 6),
                          Text(
                            '₱${c.currentAmount.toStringAsFixed(0)} / ₱${c.targetAmount.toStringAsFixed(0)} • '
                            'Due ${c.targetDate.month}/${c.targetDate.day}/${c.targetDate.year}',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (c.isActive) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () =>
                                      _openCampaignEditor(context, c),
                                  icon: const Icon(Icons.edit, size: 18),
                                  label: const Text('Modify Details'),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: theme.colorScheme.error,
                                  ),
                                  onPressed: () =>
                                      _confirmTerminate(context, c),
                                  icon: const Icon(
                                    Icons.stop_circle_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('End Early'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EditCampaignSheet extends StatefulWidget {
  final DonationController controller;
  final AdminUserModel actor;
  final DonationCampaign existing;
  final List<Map<String, dynamic>> availablePets;

  const _EditCampaignSheet({
    required this.controller,
    required this.actor,
    required this.existing,
    required this.availablePets,
  });

  @override
  State<_EditCampaignSheet> createState() => _EditCampaignSheetState();
}

class _EditCampaignSheetState extends State<_EditCampaignSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _targetAmountCtrl;
  late DateTime _targetDate;
  late Set<String> _selectedPetIds;
  late bool _useDefaultAccounts;
  late List<PaymentPlatformAccount> _customAccounts;
  XFile? _fillerFile;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e.title);
    _descCtrl = TextEditingController(text: e.description);
    _targetAmountCtrl = TextEditingController(
      text: e.targetAmount.toStringAsFixed(0),
    );
    _targetDate = e.targetDate;
    _selectedPetIds = Set<String>.from(e.concernedPetIds);
    _useDefaultAccounts = e.useDefaultAccounts;
    _customAccounts = List<PaymentPlatformAccount>.from(e.customAccounts);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _targetAmountCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_useDefaultAccounts && _customAccounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enable Org Set QRs or keep at least one platform.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final ok = await widget.controller.saveCampaign(
      actor: widget.actor,
      existingCampaignId: widget.existing.id,
      title: _titleCtrl.text,
      description: _descCtrl.text,
      concernedPetIds: _selectedPetIds.toList(),
      singlePetPhotoUrl: widget.existing.singlePetPhotoUrl,
      fillerImageFile: _fillerFile,
      existingFillerImageUrl: widget.existing.fillerImageUrl,
      targetAmount: double.parse(_targetAmountCtrl.text.trim()),
      targetDate: _targetDate,
      useDefaultAccounts: _useDefaultAccounts,
      customAccounts: _customAccounts,
    );

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Modify Campaign',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Campaign Title',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description / Message',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a message' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _targetAmountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Target Amount (PHP)',
                        prefixText: '₱ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        return (n == null || n <= 0) ? 'Invalid goal' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _targetDate,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 1),
                        ),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setState(() => _targetDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      '${_targetDate.month}/${_targetDate.day}/${_targetDate.year}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                  );
                  if (picked != null) {
                    setState(() => _fillerFile = picked);
                  }
                },
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  _fillerFile != null
                      ? 'New Filler Image Selected'
                      : 'Replace Filler Cover Image',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Use Org Set QR Codes & Account Numbers'),
                value: _useDefaultAccounts,
                onChanged: (v) => setState(() => _useDefaultAccounts = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _saveChanges,
                  child: _saving
                      ? const CircularProgressIndicator()
                      : const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrgSetAccountsSheet extends StatefulWidget {
  final DonationController controller;
  final AdminUserModel actor;

  const _OrgSetAccountsSheet({required this.controller, required this.actor});

  @override
  State<_OrgSetAccountsSheet> createState() => _OrgSetAccountsSheetState();
}

class _OrgSetAccountsSheetState extends State<_OrgSetAccountsSheet> {
  final _platformCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  XFile? _qrFile;
  bool _saving = false;

  @override
  void dispose() {
    _platformCtrl.dispose();
    _nameCtrl.dispose();
    _numberCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _addAccount() async {
    final platformName = _platformCtrl.text.trim();
    final accountNumber = _numberCtrl.text.trim();
    if (platformName.isEmpty || accountNumber.isEmpty) {
      _showMessage(
        'Enter both the platform name and account/mobile number.',
        isError: true,
      );
      return;
    }

    setState(() => _saving = true);
    late final bool ok;
    try {
      ok = await widget.controller.saveDefaultAccount(
        actor: widget.actor,
        platformName: platformName,
        accountName: _nameCtrl.text.trim(),
        accountNumber: accountNumber,
        newQrFile: _qrFile,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }

    if (!mounted) return;
    if (ok) {
      _platformCtrl.clear();
      _nameCtrl.clear();
      _numberCtrl.clear();
      setState(() => _qrFile = null);
      _showMessage('Payment account saved.');
    } else {
      _showMessage(
        widget.controller.errorMessage ?? 'Unable to save payment account.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Org Set Donation Platforms',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Available for Voluntary Donations and campaigns that enable Set QR Codes.',
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<PaymentPlatformAccount>>(
              stream: widget.controller.watchDefaultAccounts(),
              builder: (context, snap) {
                final accounts = snap.data ?? const [];
                if (accounts.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('No org payment accounts configured yet.'),
                  );
                }
                return Column(
                  children: accounts
                      .map(
                        (a) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.qr_code_2),
                          title: Text('${a.platformName} • ${a.accountNumber}'),
                          subtitle: Text(a.accountName),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () =>
                                widget.controller.deactivateDefaultAccount(
                                  actor: widget.actor,
                                  accountId: a.id,
                                ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const Divider(height: 24),
            TextField(
              controller: _platformCtrl,
              decoration: const InputDecoration(
                labelText: 'Platform Name (e.g., GCash, Maya, BPI)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Account Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _numberCtrl,
              decoration: const InputDecoration(
                labelText: 'Account / Mobile Number',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                    );
                    if (picked != null) {
                      setState(() => _qrFile = picked);
                    }
                  },
                  icon: const Icon(Icons.qr_code),
                  label: Text(_qrFile != null ? 'QR Ready' : 'Pick QR Image'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _saving ? null : _addAccount,
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save Account'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
