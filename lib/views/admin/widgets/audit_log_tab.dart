import 'package:flutter/material.dart';

import '../../../models/admin_user_model.dart';
import '../../../models/audit_log_model.dart';

class AuditLogTab extends StatefulWidget {
  final List<AuditLogModel> logs;
  final Map<String, AdminUserModel> userLookup;

  const AuditLogTab({super.key, required this.logs, required this.userLookup});

  @override
  State<AuditLogTab> createState() => _AuditLogTabState();
}

class _AuditLogTabState extends State<AuditLogTab> {
  String _actionFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final actions = {'all', ...widget.logs.map((l) => l.action)}.toList();

    final filtered = widget.logs.where((log) {
      if (_actionFilter == 'all') return true;
      return log.action == _actionFilter;
    }).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: actions.map((act) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  selected: _actionFilter == act,
                  label: Text(act == 'all' ? 'All' : _formatAction(act)),
                  onSelected: (_) => setState(() => _actionFilter = act),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No audit logs recorded yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) =>
                      _buildLogTile(filtered[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildLogTile(AuditLogModel log) {
    final targetUser = log.targetUid != null
        ? widget.userLookup[log.targetUid!]
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        title: Row(
          children: [
            _actionBadge(_formatAction(log.action)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _formatTimestamp(log.timestamp),
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 11.5, color: Colors.grey),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                log.reason,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'By ${log.actorEmail}'
                '${targetUser != null ? ' → ${targetUser.email}' : (log.targetUid != null ? ' → ${log.targetUid}' : '')}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF4B5563)),
              ),
            ],
          ),
        ),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              log.formattedDiffJson,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11.5,
                color: Color(0xFFF59E0B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBadge(String action) {
    final normalizedAction = action.toUpperCase();
    final isDestructive =
        normalizedAction.contains('REJECT') ||
        normalizedAction.contains('SUSPEND') ||
        normalizedAction.contains('RELEASE');
    final bg = isDestructive
        ? const Color(0xFFFEE2E2)
        : const Color(0xFFDCFCE7);
    final fg = isDestructive
        ? const Color(0xFF991B1B)
        : const Color(0xFF166534);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        action,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }

  String _formatAction(String action) =>
      action.replaceAll('_', ' ').toLowerCase();

  String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$min';
  }
}
