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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search users',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children:
                [
                  ('all', 'All'),
                  ('staff', 'Staff'),
                  ('suspended', 'Suspended'),
                ].map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: _filterMode == entry.$1,
                      label: Text(entry.$2),
                      onSelected: (_) => setState(() => _filterMode = entry.$1),
                    ),
                  );
                }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No users match your filter.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) =>
                      _buildUserCard(context, filtered[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildUserCard(BuildContext context, AdminUserModel user) {
    final isProtectedAccount =
        user.uid == widget.currentStaffUser.uid || user.role == 'admin';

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${user.email} • ${user.stakeholderType} • '
                        '${user.careIndex} pts • '
                        '${user.completedQuestsCount} quests',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF4B5563),
                        ),
                      ),
                    ],
                  ),
                ),
                _roleChip(user.role),
              ],
            ),
            const SizedBox(height: 8),
            if (isProtectedAccount)
              const Text(
                'Protected account',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.tune, size: 16),
                    label: const Text('Adjust points'),
                    onPressed: () => _showAdjustPointsDialog(context, user),
                  ),
                  if (widget.currentStaffUser.isAdmin)
                    TextButton.icon(
                      icon: const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 16,
                      ),
                      label: const Text('Change role'),
                      onPressed: () => _showChangeRoleDialog(context, user),
                    ),
                  TextButton.icon(
                    icon: Icon(
                      user.isSuspended ? Icons.lock_open : Icons.block,
                      size: 16,
                    ),
                    label: Text(
                      user.isSuspended ? 'Reactivate' : 'Suspend',
                      style: TextStyle(
                        color: user.isSuspended
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB91C1C),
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

  Widget _roleChip(String role) {
    return Text(
      role,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xFF475569),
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
          title: Text('Adjust Care Index • ${user.fullName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current Score: ${user.careIndex} pts (Floor: 0)'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children:
                    [
                      (5, '+5 Urgent Bonus', 'Urgent care response bonus'),
                      (
                        -5,
                        '-5 Late Cancel',
                        'Shift late cancellation (< 2 hrs)',
                      ),
                      (-12, '-12 No-Show', 'Unexcused shift no-show'),
                    ].map((preset) {
                      return ChoiceChip(
                        label: Text(preset.$2),
                        selected: selectedDelta == preset.$1,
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
                decoration: const InputDecoration(
                  labelText: 'Audit Log Reason',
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
          title: Text('Change Role • ${user.fullName}'),
          content: DropdownButtonFormField<String>(
            initialValue: selectedRole,
            decoration: const InputDecoration(border: OutlineInputBorder()),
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
        title: Text(
          suspending
              ? 'Suspend ${user.fullName}?'
              : 'Reactivate ${user.fullName}?',
        ),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Audit Log Reason',
            border: OutlineInputBorder(),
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
        backgroundColor: ok ? const Color(0xFF166534) : Colors.red.shade800,
      ),
    );
  }
}
