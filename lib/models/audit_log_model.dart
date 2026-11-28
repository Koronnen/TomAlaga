import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class AuditLogModel {
  final String logId;
  final String action;
  final String actorUid;
  final String actorEmail;
  final String? targetUid;
  final String? questId;
  final bool? reopened;
  final String reason;
  final Map<String, dynamic> beforeDiff;
  final Map<String, dynamic> afterDiff;
  final DateTime timestamp;

  const AuditLogModel({
    required this.logId,
    required this.action,
    required this.actorUid,
    required this.actorEmail,
    this.targetUid,
    this.questId,
    this.reopened,
    required this.reason,
    required this.beforeDiff,
    required this.afterDiff,
    required this.timestamp,
  });

  factory AuditLogModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final diff = Map<String, dynamic>.from(data['diff'] as Map? ?? {});
    final rawTs = data['timestamp'];

    return AuditLogModel(
      logId: doc.id,
      action: (data['action'] ?? 'UNKNOWN') as String,
      actorUid: (data['actorUid'] ?? '') as String,
      actorEmail: (data['actorEmail'] ?? 'unknown@ust.edu.ph') as String,
      targetUid: data['targetUid'] as String?,
      questId: data['questId'] as String?,
      reopened: data['reopened'] as bool?,
      reason: (data['reason'] ?? '') as String,
      beforeDiff: Map<String, dynamic>.from(diff['before'] as Map? ?? {}),
      afterDiff: Map<String, dynamic>.from(diff['after'] as Map? ?? {}),
      timestamp: rawTs is Timestamp ? rawTs.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'action': action,
      'actorUid': actorUid,
      'actorEmail': actorEmail,
      if (targetUid != null) 'targetUid': targetUid,
      if (questId != null) 'questId': questId,
      if (reopened != null) 'reopened': reopened,
      'reason': reason,
      'diff': {'before': beforeDiff, 'after': afterDiff},
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  String get formattedDiffJson {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'logId': logId,
      'action': action,
      'actorEmail': actorEmail,
      if (targetUid != null) 'targetUid': targetUid,
      if (questId != null) 'questId': questId,
      if (reopened != null) 'reopened': reopened,
      'reason': reason,
      'diff': {'before': beforeDiff, 'after': afterDiff},
    });
  }
}
