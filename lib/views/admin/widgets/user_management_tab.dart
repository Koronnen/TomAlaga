import 'package:flutter/material.dart';

import '../../../controllers/admin_controller.dart';
import '../../../models/admin_user_model.dart';

class UserManagementTab extends StatefulWidget {
  final AdminUserModel currentStaffUser;
  final List<AdminUserModel> users;
  final AdminController adminController;

  const UserManagementTab({
    super.key,
    required this.currentStaffUser,
    required this.users,
    required this.adminController,
  });

  @override
  State<UserManagementTab> createState() => _UserManagementTabState();
}

class _UserManagementTabState extends State<UserManagementTab> {
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);
  static const Color _surface = Color(0xFFFAF8F2);

  String _searchQuery = '';
  String _filterMode = 'all';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.users.where((u) {
      final matchesFilter = switch (_filterMode) {
        'staff' => u.role == 'coordinator' || u.role == 'admin',
        'suspended' => u.isSuspended,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return u.fullName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q);
    }).toList();

    return ColoredBox(
      color: _surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search users by name or email',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF94A3B8),
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: Color(0xFF64748B),
                ),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _black, width: 1.5),
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                ('all', 'All'),
                ('staff', 'Staff'),
                ('suspended', 'Suspended'),
              ].map((entry) {
                final selected = _filterMode == entry.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.$2),
                    selected: selected,
                    onSelected: (_) => setState(() => _filterMode = entry.$1),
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
              }).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'No users match your filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                    children: [
                      Text(
                        'VOLUNTEERS & STAFF (${filtered.length})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const Text(
                        'Manage Care Index adjustments, staff roles & account status',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...filtered.map((user) => _buildUserCard(context, user)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(BuildContext context, AdminUserModel user) {
    final isProtectedAccount =
        user.uid == widget.currentStaffUser.uid || user.role == 'admin';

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
                _roleChip(user.role),
                if (user.isSuspended) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'SUSPENDED',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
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
                    '${user.careIndex} pts',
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
              user.fullName,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              user.email,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _metaTag(Icons.badge_outlined, user.stakeholderType),
                _metaTag(
                  Icons.check_circle_outline_rounded,
                  '${user.completedQuestsCount} quests completed',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isProtectedAccount)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: Color(0xFF64748B),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Protected account',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _black,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.tune, size: 15),
                    label: const Text(
                      'Adjust points',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => _showAdjustPointsDialog(context, user),
                  ),
                  if (widget.currentStaffUser.isAdmin)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _black,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 15,
                      ),
                      label: const Text(
                        'Change role',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () => _showChangeRoleDialog(context, user),
                    ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: user.isSuspended
                          ? const Color(0xFF15803D)
                          : const Color(0xFFB91C1C),
                      side: BorderSide(
                        color: user.isSuspended
                            ? const Color(0xFF86EFAC)
                            : const Color(0xFFFECACA),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: Icon(
                      user.isSuspended ? Icons.lock_open : Icons.block,
                      size: 15,
                    ),
                    label: Text(
                      user.isSuspended ? 'Reactivate' : 'Suspend',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => _showSuspendDialog(context, user),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _metaTag(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF64748B)),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF475569),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _roleChip(String role) {
    final (bg, fg) = switch (role) {
      'admin' => (const Color(0xFF18181B), const Color(0xFFFEC00F)),
      'coordinator' => (
          const Color(0xFF0D9488).withValues(alpha: 0.12),
          const Color(0xFF0D9488),
        ),
      _ => (const Color(0xFFF1F5F9), const Color(0xFF475569)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: fg,
        ),
      ),
    );
  }

  Future<void> _showAdjustPointsDialog(
    BuildContext context,
    AdminUserModel user,
  ) async {
    int selectedDelta = 5;
    final reasonCtrl = TextEditingController(
      text: 'Urgent care response bonus',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Adjust Care Index • ${user.fullName}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current Score: ${user.careIndex} pts (Floor: 0)'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  (5, '+5 Urgent Bonus', 'Urgent care response bonus'),
                  (-5, '-5 Late Cancel', 'Shift late cancellation (< 2 hrs)'),
                  (-12, '-12 No-Show', 'Unexcused shift no-show'),
                ].map((preset) {
                  final selected = selectedDelta == preset.$1;
                  return ChoiceChip(
                    label: Text(preset.$2),
                    selected: selected,
                    selectedColor: _black,
                    checkmarkColor: _ustGold,
                    backgroundColor: const Color(0xFFF1F5F9),
                    labelStyle: TextStyle(
                      color: selected ? _ustGold : const Color(0xFF334155),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide.none,
                    onSelected: (_) => setDialogState(() {
                      selectedDelta = preset.$1;
                      reasonCtrl.text = preset.$3;
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                decoration: InputDecoration(
                  labelText: 'Audit Log Reason',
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
              child: const Text('Apply Adjustment'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final ok = await widget.adminController.adjustUserCareIndex(
      actor: widget.currentStaffUser,
      targetUid: user.uid,
      delta: selectedDelta,
      reason: reasonCtrl.text,
    );
    if (!context.mounted) return;
    _notify(context, ok, 'Care Index updated and logged.');
  }

  Future<void> _showChangeRoleDialog(
    BuildContext context,
    AdminUserModel user,
  ) async {
    String selectedRole = user.role;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Change Role • ${user.fullName}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          content: DropdownButtonFormField<String>(
            initialValue: selectedRole,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'volunteer', child: Text('Volunteer')),
              DropdownMenuItem(
                value: 'coordinator',
                child: Text('Coordinator'),
              ),
              DropdownMenuItem(value: 'admin', child: Text('Admin')),
            ],
            onChanged: (val) {
              if (val != null) setDialogState(() => selectedRole = val);
            },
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
              child: const Text('Save Role'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final ok = await widget.adminController.changeUserRole(
      actor: widget.currentStaffUser,
      targetUid: user.uid,
      newRole: selectedRole,
    );
    if (!context.mounted) return;
    _notify(context, ok, 'User role updated to $selectedRole.');
  }

  Future<void> _showSuspendDialog(
    BuildContext context,
    AdminUserModel user,
  ) async {
    final suspending = !user.isSuspended;
    final reasonCtrl = TextEditingController(
      text: suspending
          ? 'Repeated invalid quest submissions'
          : 'Appeal reviewed and account restored',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          suspending
              ? 'Suspend ${user.fullName}?'
              : 'Reactivate ${user.fullName}?',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: TextField(
          controller: reasonCtrl,
          decoration: InputDecoration(
            labelText: 'Audit Log Reason',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: suspending
                  ? const Color(0xFFB91C1C)
                  : const Color(0xFF15803D),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(suspending ? 'Suspend Account' : 'Reactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final ok = await widget.adminController.setUserSuspended(
      actor: widget.currentStaffUser,
      targetUid: user.uid,
      suspend: suspending,
      reason: reasonCtrl.text,
    );
    if (!context.mounted) return;
    _notify(
      context,
      ok,
      suspending ? 'Account suspended.' : 'Account reactivated.',
    );
  }

  void _notify(BuildContext context, bool ok, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? msg : (widget.adminController.errorMessage ?? 'Action failed.'),
        ),
        backgroundColor: ok ? _black : Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}