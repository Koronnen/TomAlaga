import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  static const Color _black = Color(0xFF18181B);
  static const Color _ustGold = Color(0xFFFEC00F);
  static const Color _surface = Color(0xFFFAF8F2);

  String _actionFilter = 'all';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final actions = {'all', ...widget.logs.map((l) => l.action)}.toList();
    final activeFilter = actions.contains(_actionFilter) ? _actionFilter : 'all';

    final filtered = widget.logs.where((log) {
      if (activeFilter != 'all' && log.action != activeFilter) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;

      final q = _searchQuery.toLowerCase();
      final targetUser = log.targetUid != null
          ? widget.userLookup[log.targetUid!]
          : null;

      return log.reason.toLowerCase().contains(q) ||
          log.action.toLowerCase().contains(q) ||
          log.actorEmail.toLowerCase().contains(q) ||
          (targetUser?.email.toLowerCase().contains(q) ?? false) ||
          (targetUser?.fullName.toLowerCase().contains(q) ?? false) ||
          (log.targetUid?.toLowerCase().contains(q) ?? false);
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
                hintText: 'Search by reason, action, or email',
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
              children: actions.map((act) {
                final selected = activeFilter == act;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(act == 'all' ? 'All' : _formatChipLabel(act)),
                    selected: selected,
                    onSelected: (_) => setState(() => _actionFilter = act),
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
                        'No audit logs match your filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                    children: [
                      Text(
                        'AUDIT TRAIL (${filtered.length})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const Text(
                        'Tap any entry to inspect before/after JSON payloads',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...filtered.map(_buildLogTile),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogTile(AuditLogModel log) {
    final targetUser = log.targetUid != null
        ? widget.userLookup[log.targetUid!]
        : null;
    final targetLabel = targetUser != null
        ? '${targetUser.fullName} (${targetUser.email})'
        : log.targetUid;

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
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          iconColor: _black,
          collapsedIconColor: const Color(0xFF64748B),
          title: Row(
            children: [
              _actionBadge(_formatAction(log.action)),
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 13,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatTimestamp(log.timestamp),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.reason,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                _metaTag(
                  Icons.admin_panel_settings_outlined,
                  'By ${log.actorEmail}',
                ),
                if (targetLabel != null && targetLabel.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  _metaTag(
                    Icons.person_outline_rounded,
                    'Target: $targetLabel',
                  ),
                ],
              ],
            ),
          ),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _black,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'STATE DIFF PAYLOAD',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: Color(0xFFA1A1AA),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: log.formattedDiffJson),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Audit payload copied.'),
                              backgroundColor: _black,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.copy_rounded,
                                size: 13,
                                color: _ustGold,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Copy',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _ustGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    log.formattedDiffJson,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      height: 1.4,
                      color: _ustGold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaTag(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFF64748B)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF475569),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionBadge(String action) {
    final normalized = action.toUpperCase();
    final isDestructive =
        normalized.contains('REJECT') ||
        normalized.contains('SUSPEND') ||
        normalized.contains('RELEASE') ||
        normalized.contains('TERMINATE') ||
        normalized.contains('FALSE');
    final isAdjustment =
        normalized.contains('ADJUST') ||
        normalized.contains('EDIT') ||
        normalized.contains('MODIFY') ||
        normalized.contains('INCORRECT');

    final (bg, fg) = isDestructive
        ? (const Color(0xFFFEE2E2), const Color(0xFF991B1B))
        : isAdjustment
        ? (const Color(0xFFFEF3C7), const Color(0xFF92400E))
        : (const Color(0xFFDCFCE7), const Color(0xFF166534));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        normalized,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: fg,
        ),
      ),
    );
  }

  String _formatAction(String action) =>
      action.replaceAll('_', ' ').trim();

  String _formatChipLabel(String action) {
    final words = action.replaceAll('_', ' ').trim().split(RegExp(r'\s+'));
    return words
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$min';
  }
}