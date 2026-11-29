import 'package:flutter/material.dart';

import '../../../controllers/admin_controller.dart';
import '../../../controllers/quest_controller.dart';
import '../../../models/admin_user_model.dart';
import '../../../models/quest_model.dart';

class QuestCustodyTab extends StatefulWidget {
  final AdminUserModel currentStaffUser;
  final List<QuestModel> quests;
  final Map<String, AdminUserModel> userLookup;
  final AdminController adminController;
  final QuestController questController;

  const QuestCustodyTab({
    super.key,
    required this.currentStaffUser,
    required this.quests,
    required this.userLookup,
    required this.adminController,
    required this.questController,
  });

  @override
  State<QuestCustodyTab> createState() => _QuestCustodyTabState();
}

class _QuestCustodyTabState extends State<QuestCustodyTab> {
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);
  static const Color _surface = Color(0xFFFAF8F2);

  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.quests.where((q) {
      if (_statusFilter == 'all') return true;
      return q.status == _statusFilter;
    }).toList();

    return ColoredBox(
      color: _surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: ['All', 'Open', 'Claimed', 'Completed', 'Rejected'].map(
                (label) {
                  final value = label.toLowerCase();
                  final selected = _statusFilter == value;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) => setState(() => _statusFilter = value),
                      selectedColor: _black,
                      checkmarkColor: _ustGold,
                      backgroundColor: const Color(0xFFF1F5F9),
                      labelStyle: TextStyle(
                        color: selected ? _ustGold : const Color(0xFF334155),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      visualDensity: VisualDensity.compact,
                      side: BorderSide.none,
                    ),
                  );
                },
              ).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'No quests match this filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                    children: [
                      Text(
                        'QUEST CUSTODY (${filtered.length})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const Text(
                        'Monitor active runs, release stale claims & review proofs',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...filtered.map(
                        (quest) => _buildQuestCard(context, quest),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestCard(BuildContext context, QuestModel quest) {
    final claimer = quest.claimedByUid != null
        ? widget.userLookup[quest.claimedByUid!]
        : null;
    final now = DateTime.now();
    final isWithinSchedule = now.isBefore(quest.deadlineAt);
    final remaining = quest.deadlineAt.difference(now);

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
                _statusBadge(quest.status),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (quest.isHealthcare
                            ? const Color(0xFF0D9488)
                            : const Color(0xFFD97706))
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    quest.isHealthcare ? 'HEALTHCARE' : 'FEEDING',
                    style: TextStyle(
                      color: quest.isHealthcare
                          ? const Color(0xFF0D9488)
                          : const Color(0xFFD97706),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _ustGold.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${quest.rewardPoints} pts',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _black,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              quest.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _metaTag(Icons.location_on_outlined, quest.zoneName),
                if (quest.petName != null && quest.petName!.isNotEmpty)
                  _metaTag(Icons.pets_rounded, quest.petName!),
                _metaTag(
                  Icons.schedule_rounded,
                  isWithinSchedule
                      ? '${remaining.inMinutes}m remaining'
                      : 'Schedule window expired',
                  textColor: isWithinSchedule
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB91C1C),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _metaTag(
              Icons.person_outline_rounded,
              quest.claimedByEmail != null
                  ? '${claimer?.fullName ?? 'Volunteer'} (${quest.claimedByEmail})'
                  : 'Unclaimed — available on board',
            ),
            if (quest.proofPhotoUrl != null &&
                quest.proofPhotoUrl!.isNotEmpty) ...[
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _showProofPreview(context, quest),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          quest.proofPhotoUrl!,
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 52,
                            height: 52,
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'View submitted proof',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            if (quest.proofNote != null &&
                                quest.proofNote!.isNotEmpty)
                              Text(
                                '“${quest.proofNote}”',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: Color(0xFF475569),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (quest.status == 'claimed' || quest.status == 'completed') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: quest.status == 'claimed'
                    ? OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _black,
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.lock_open_outlined, size: 16),
                        label: const Text(
                          'Release Claim',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => _confirmForceRelease(context, quest),
                      )
                    : FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFB91C1C),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.undo_outlined, size: 16),
                        label: const Text(
                          'Reject Proof',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => _confirmRejectProof(
                          context,
                          quest,
                          isWithinSchedule,
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metaTag(IconData icon, String label, {Color? textColor}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: textColor ?? const Color(0xFF64748B)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: textColor ?? const Color(0xFF475569),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(String status) {
    final (bg, fg) = switch (status) {
      'open' => (const Color(0xFFDCFCE7), const Color(0xFF166534)),
      'claimed' => (const Color(0xFFFEF3C7), const Color(0xFF92400E)),
      'completed' => (const Color(0xFFDBEAFE), const Color(0xFF1E40AF)),
      _ => (const Color(0xFFFEE2E2), const Color(0xFF991B1B)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: fg,
        ),
      ),
    );
  }

  void _showProofPreview(BuildContext context, QuestModel quest) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          quest.title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(quest.proofPhotoUrl!, fit: BoxFit.contain),
            ),
            if (quest.proofNote != null && quest.proofNote!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Volunteer Note: ${quest.proofNote}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmForceRelease(
    BuildContext context,
    QuestModel quest,
  ) async {
    final reasonCtrl = TextEditingController(
      text: 'Volunteer inactive past expected window',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Release claim?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Return "${quest.title}" to the open quests list?'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                labelText: 'Reason',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _black,
              foregroundColor: _ustGold,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Release'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final ok = await widget.adminController.forceReleaseQuest(
      actor: widget.currentStaffUser,
      questId: quest.questId,
      reason: reasonCtrl.text,
    );
    if (!context.mounted) return;
    _showResultSnackBar(
      context,
      ok,
      'Quest lock released and logged.',
      widget.adminController.errorMessage,
    );
  }

  Future<void> _confirmRejectProof(
    BuildContext context,
    QuestModel quest,
    bool isWithinSchedule,
  ) async {
    final reasonCtrl = TextEditingController(
      text: 'Blurry or unrelated proof photo',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Reject proof?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will deduct ${quest.rewardPoints} points and one completed quest. '
              '${isWithinSchedule ? 'The quest will reopen.' : 'The quest deadline has passed.'}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                labelText: 'Reason',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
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
            child: const Text('Reject proof'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final ok = await widget.questController.rejectQuestProof(
      questId: quest.questId,
      staffUid: widget.currentStaffUser.uid,
      staffEmail: widget.currentStaffUser.email,
      staffRole: widget.currentStaffUser.role,
      isStaffSuspended: widget.currentStaffUser.isSuspended,
      reason: reasonCtrl.text,
    );
    if (!context.mounted) return;
    _showResultSnackBar(
      context,
      ok,
      isWithinSchedule
          ? 'Proof rejected, points revoked, and quest reopened.'
          : 'Proof rejected and points revoked.',
      widget.questController.errorMessage,
    );
  }

  void _showResultSnackBar(
    BuildContext context,
    bool success,
    String successMsg,
    String? errorMsg,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? successMsg : (errorMsg ?? 'Action failed.')),
        backgroundColor: success ? _black : Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}