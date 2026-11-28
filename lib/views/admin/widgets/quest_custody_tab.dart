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
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.quests.where((q) {
      if (_statusFilter == 'all') return true;
      return q.status == _statusFilter;
    }).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: ['All', 'Open', 'Claimed', 'Completed', 'Rejected']
                .map(
                  (label) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: _statusFilter == label.toLowerCase(),
                      label: Text(label),
                      onSelected: (_) =>
                          setState(() => _statusFilter = label.toLowerCase()),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No quests match this filter.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) =>
                      _buildQuestCard(context, filtered[index]),
                ),
        ),
      ],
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
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _statusBadge(quest.status),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    quest.zoneName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ),
                Text(
                  '+${quest.rewardPoints} pts',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF18181B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              quest.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            if (quest.petName != null && quest.petName!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'Target Pet: ${quest.petName}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF4B5563)),
              ),
            ],
            const Divider(height: 18),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    quest.claimedByEmail != null
                        ? '${claimer?.fullName ?? 'Volunteer'} (${quest.claimedByEmail})'
                        : 'Unclaimed — available on board',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.schedule, size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  isWithinSchedule
                      ? 'Schedule window: ${remaining.inMinutes}m remaining'
                      : 'Schedule window expired',
                  style: TextStyle(
                    fontSize: 12,
                    color: isWithinSchedule
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
            if (quest.proofPhotoUrl != null &&
                quest.proofPhotoUrl!.isNotEmpty) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: () => _showProofPreview(context, quest),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        quest.proofPhotoUrl!,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 56,
                          height: 56,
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
                            'View proof',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF18181B),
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
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (quest.status == 'claimed' || quest.status == 'completed') ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (quest.status == 'claimed')
                    OutlinedButton.icon(
                      icon: const Icon(Icons.lock_open_outlined, size: 16),
                      label: const Text('Release claim'),
                      onPressed: () => _confirmForceRelease(context, quest),
                    ),
                  if (quest.status == 'completed')
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFB91C1C),
                      ),
                      icon: const Icon(Icons.undo_outlined, size: 16),
                      label: const Text('Reject proof'),
                      onPressed: () =>
                          _confirmRejectProof(context, quest, isWithinSchedule),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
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
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }

  void _showProofPreview(BuildContext context, QuestModel quest) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(quest.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(quest.proofPhotoUrl!, fit: BoxFit.contain),
            ),
            if (quest.proofNote != null && quest.proofNote!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Volunteer Note: ${quest.proofNote}'),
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
        title: const Text('Release claim?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Return "${quest.title}" to the open quests list?'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason',
                border: OutlineInputBorder(),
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
        title: const Text('Reject proof?'),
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
              decoration: const InputDecoration(
                labelText: 'Reason',
                border: OutlineInputBorder(),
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
        backgroundColor: success
            ? const Color(0xFF166534)
            : Colors.red.shade800,
      ),
    );
  }
}
