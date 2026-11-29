import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/donation_controller.dart';
import '../../models/admin_user_model.dart';
import '../../models/donation_campaign_model.dart';
import '../../models/payment_platform_account.dart';
import 'admin_donation_verification_view.dart';

typedef PetMap = Map<String, dynamic>;

/// Drop-in tab for AdminConsoleView combining Proof Verification & Campaign Management.
class AdminDonationsTab extends StatefulWidget {
  final DonationController controller;
  final AdminUserModel currentStaff;
  final List<PetMap> availablePets;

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
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);
  static const Color _surface = Color(0xFFFAF8F2);

  int _subTab = 0; // 0 = Verify Proofs, 1 = Manage Campaigns & Org QRs

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('Verify Proofs'),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('Manage Campaigns'),
                  ),
                ],
                selected: {_subTab},
                onSelectionChanged: (s) => setState(() => _subTab = s.first),
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return _black;
                    }
                    return const Color(0xFFF1F5F9);
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return _ustGold;
                    }
                    return _black;
                  }),
                  side: const WidgetStatePropertyAll(
                    BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  textStyle: const WidgetStatePropertyAll(
                    TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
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
      ),
    );
  }
}

class AdminCampaignManagementView extends StatelessWidget {
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);
  static const Color _surface = Color(0xFFFAF8F2);

  final DonationController controller;
  final AdminUserModel currentStaff;
  final List<PetMap> availablePets;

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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'End Campaign Early?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Text(
          'Terminate "${campaign.title}" now? It will be removed from the Quests Campaigns tab immediately, while any unreviewed proofs remain verifiable in Verify Proofs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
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
    return ColoredBox(
      color: _surface,
      child: Column(
        children: [
          // Org Set QR Codes & Account Numbers Configuration Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _openDefaultAccountsManager(context),
                style: FilledButton.styleFrom(
                  backgroundColor: _black,
                  foregroundColor: _ustGold,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                label: const Text(
                  'Manage Org Set QR Codes & Account Numbers',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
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
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'No campaigns yet. Coordinators and admins can create campaigns from the Quests tab.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                  children: [
                    Text(
                      'ALL CAMPAIGNS (${campaigns.length})',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const Text(
                      'Edit campaign goals, cover assets & active status',
                      style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                    const SizedBox(height: 10),
                    ...campaigns.map((c) {
                      final targetDateStr =
                          '${c.targetDate.month}/${c.targetDate.day}/${c.targetDate.year}';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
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
                                      color: c.isActive
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      c.status.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                        color: c.isActive
                                            ? const Color(0xFF166534)
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.schedule_rounded,
                                        size: 14,
                                        color: Color(0xFF64748B),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Due $targetDateStr',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                c.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                c.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '₱${c.currentAmount.toStringAsFixed(0)} raised',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                  Text(
                                    'Goal: ₱${c.targetAmount.toStringAsFixed(0)}',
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
                                  value: c.progress,
                                  minHeight: 8,
                                  backgroundColor: const Color(0xFFE2E8F0),
                                  color: const Color(0xFF16A34A),
                                ),
                              ),
                              if (c.isActive) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: _black,
                                          side: const BorderSide(
                                            color: Color(0xFFCBD5E1),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        onPressed: () =>
                                            _openCampaignEditor(context, c),
                                        icon: const Icon(Icons.edit, size: 16),
                                        label: const Text(
                                          'Modify Details',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color(
                                            0xFFB91C1C,
                                          ),
                                          side: const BorderSide(
                                            color: Color(0xFFFECACA),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        onPressed: () =>
                                            _confirmTerminate(context, c),
                                        icon: const Icon(
                                          Icons.stop_circle_outlined,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'End Early',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EditCampaignSheet extends StatefulWidget {
  final DonationController controller;
  final AdminUserModel actor;
  final DonationCampaign existing;
  final List<PetMap> availablePets;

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
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);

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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFB91C1C)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFB91C1C), width: 1.5),
      ),
    );
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_useDefaultAccounts && _customAccounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enable Org Set QRs or keep at least one platform.'),
          behavior: SnackBarBehavior.floating,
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
      padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Modify Campaign',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleCtrl,
                decoration: _inputDecoration(label: 'Campaign Title'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: _inputDecoration(label: 'Description / Message'),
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
                      decoration: _inputDecoration(
                        label: 'Target Amount (PHP)',
                        prefixText: '₱ ',
                      ),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        return (n == null || n <= 0) ? 'Invalid goal' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _black,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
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
                style: OutlinedButton.styleFrom(
                  foregroundColor: _black,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final picked = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                  );
                  if (picked != null) {
                    setState(() => _fillerFile = picked);
                  }
                },
                icon: const Icon(Icons.image_outlined, size: 18),
                label: Text(
                  _fillerFile != null
                      ? 'New Filler Image Selected'
                      : 'Replace Filler Cover Image',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: _ustGold,
                activeTrackColor: _black,
                title: const Text(
                  'Use Org Set QR Codes & Account Numbers',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                value: _useDefaultAccounts,
                onChanged: (v) => setState(() => _useDefaultAccounts = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _saveChanges,
                  style: FilledButton.styleFrom(
                    backgroundColor: _black,
                    foregroundColor: _ustGold,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _ustGold,
                          ),
                        )
                      : const Text(
                          'Save Changes',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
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
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);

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

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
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

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : _black,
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
      padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Org Set Donation Platforms',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Available for Voluntary Donations and campaigns that enable Set QR Codes.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<PaymentPlatformAccount>>(
              stream: widget.controller.watchDefaultAccounts(),
              builder: (context, snap) {
                final accounts = snap.data ?? const [];
                if (accounts.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No org payment accounts configured yet.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  );
                }
                return Column(
                  children: accounts
                      .map(
                        (a) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _ustGold.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.qr_code_2,
                                color: _black,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              '${a.platformName} • ${a.accountNumber}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              a.accountName,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Color(0xFFB91C1C),
                              ),
                              onPressed: () =>
                                  widget.controller.deactivateDefaultAccount(
                                    actor: widget.actor,
                                    accountId: a.id,
                                  ),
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
              decoration: _inputDecoration(
                'Platform Name (e.g., GCash, Maya, BPI)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              decoration: _inputDecoration('Account Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _numberCtrl,
              decoration: _inputDecoration('Account / Mobile Number'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _black,
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                    );
                    if (picked != null) {
                      setState(() => _qrFile = picked);
                    }
                  },
                  icon: const Icon(Icons.qr_code, size: 18),
                  label: Text(_qrFile != null ? 'QR Ready' : 'Pick QR Image'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _saving ? null : _addAccount,
                  style: FilledButton.styleFrom(
                    backgroundColor: _black,
                    foregroundColor: _ustGold,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _ustGold,
                          ),
                        )
                      : const Text(
                          'Save Account',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}