import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/admin_user_model.dart';
import '../models/audit_log_model.dart';

class AdminController extends ChangeNotifier {
  final FirebaseFirestore _firestore;

  bool _isLoading = false;
  String? _errorMessage;

  AdminController({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Stream<List<AdminUserModel>> watchUsers() {
    return _firestore
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(AdminUserModel.fromFirestore).toList());
  }

  Stream<List<AuditLogModel>> watchAuditLogs({int limit = 100}) {
    return _firestore
        .collection('audit_logs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(AuditLogModel.fromFirestore).toList());
  }

  bool _verifyStaffAccess(AdminUserModel actor, {bool requireAdmin = false}) {
    if (actor.isSuspended) {
      _errorMessage = 'Your staff account is currently suspended.';
      notifyListeners();
      return false;
    }
    if (requireAdmin && actor.role != 'admin') {
      _errorMessage = 'Only full admins can change user roles.';
      notifyListeners();
      return false;
    }
    if (!requireAdmin && !actor.isStaff) {
      _errorMessage = 'Coordinator or admin privileges required.';
      notifyListeners();
      return false;
    }
    return true;
  }

  bool _denySelfEdit(AdminUserModel actor, String targetUid) {
    if (actor.uid != targetUid) return false;
    _errorMessage = 'You cannot edit your own account.';
    notifyListeners();
    return true;
  }

  void _ensureTargetIsNotAdmin(
    DocumentSnapshot<Map<String, dynamic>> targetSnap,
  ) {
    if ((targetSnap.data()?['role'] ?? 'volunteer') == 'admin') {
      throw StateError('Admin accounts are protected from editing.');
    }
  }

  /// Promote or demote a user's RBAC role ('volunteer', 'coordinator', 'admin').
  Future<bool> changeUserRole({
    required AdminUserModel actor,
    required String targetUid,
    required String newRole,
    String? reason,
  }) async {
    if (!_verifyStaffAccess(actor, requireAdmin: true)) return false;
    if (_denySelfEdit(actor, targetUid)) return false;
    if (!['volunteer', 'coordinator', 'admin'].contains(newRole)) {
      _errorMessage = 'Invalid role: $newRole';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _errorMessage = null;

    final trimmedReason = (reason ?? '').trim().isEmpty
        ? 'Role updated to $newRole by admin'
        : reason!.trim();

    try {
      final userRef = _firestore.collection('users').doc(targetUid);
      final auditRef = _firestore.collection('audit_logs').doc();

      await _firestore.runTransaction((tx) async {
        final userSnap = await tx.get(userRef);
        if (!userSnap.exists) throw StateError('Target user not found.');
        _ensureTargetIsNotAdmin(userSnap);

        final prevRole = (userSnap.data()?['role'] ?? 'volunteer') as String;
        if (prevRole == newRole) return;

        tx.update(userRef, {'role': newRole});

        tx.set(auditRef, {
          'action': 'CHANGE_ROLE',
          'actorUid': actor.uid,
          'actorEmail': actor.email,
          'targetUid': targetUid,
          'reason': trimmedReason,
          'diff': {
            'before': {'role': prevRole},
            'after': {'role': newRole},
          },
          'timestamp': FieldValue.serverTimestamp(),
        });
      });

      return true;
    } catch (e) {
      _errorMessage = e is StateError ? e.message : 'Failed to update role: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Suspend or reactivate an account immediately.
  Future<bool> setUserSuspended({
    required AdminUserModel actor,
    required String targetUid,
    required bool suspend,
    required String reason,
  }) async {
    if (!_verifyStaffAccess(actor)) return false;
    if (_denySelfEdit(actor, targetUid)) return false;

    _setLoading(true);
    _errorMessage = null;

    final trimmedReason = reason.trim().isEmpty
        ? (suspend
              ? 'Account suspended by campus coordinator/admin'
              : 'Account suspension lifted')
        : reason.trim();

    try {
      final userRef = _firestore.collection('users').doc(targetUid);
      final auditRef = _firestore.collection('audit_logs').doc();

      await _firestore.runTransaction((tx) async {
        final userSnap = await tx.get(userRef);
        if (!userSnap.exists) throw StateError('Target user not found.');
        _ensureTargetIsNotAdmin(userSnap);

        final prevSuspended =
            (userSnap.data()?['isSuspended'] ?? false) as bool;
        if (prevSuspended == suspend) return;

        tx.update(userRef, {'isSuspended': suspend});

        tx.set(auditRef, {
          'action': suspend ? 'SUSPEND_USER' : 'REACTIVATE_USER',
          'actorUid': actor.uid,
          'actorEmail': actor.email,
          'targetUid': targetUid,
          'reason': trimmedReason,
          'diff': {
            'before': {'isSuspended': prevSuspended},
            'after': {'isSuspended': suspend},
          },
          'timestamp': FieldValue.serverTimestamp(),
        });
      });

      return true;
    } catch (e) {
      _errorMessage = e is StateError
          ? e.message
          : 'Failed to update suspension state: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Apply a manual Care Index bonus or penalty, strictly clamped at a 0 floor.
  Future<bool> adjustUserCareIndex({
    required AdminUserModel actor,
    required String targetUid,
    required int delta,
    required String reason,
  }) async {
    if (!_verifyStaffAccess(actor)) return false;
    if (_denySelfEdit(actor, targetUid)) return false;
    if (delta == 0) {
      _errorMessage = 'Point adjustment must be non-zero.';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _errorMessage = null;

    final trimmedReason = reason.trim().isEmpty
        ? (delta > 0
              ? 'Coordinator bonus (+$delta pts)'
              : 'Coordinator penalty ($delta pts)')
        : reason.trim();

    try {
      final userRef = _firestore.collection('users').doc(targetUid);
      final auditRef = _firestore.collection('audit_logs').doc();

      await _firestore.runTransaction((tx) async {
        final userSnap = await tx.get(userRef);
        if (!userSnap.exists) throw StateError('Target user not found.');
        _ensureTargetIsNotAdmin(userSnap);

        final prevScore = (userSnap.data()?['careIndex'] as num?)?.toInt() ?? 0;
        final nextScore = (prevScore + delta).clamp(0, 999999);

        tx.update(userRef, {'careIndex': nextScore});

        tx.set(auditRef, {
          'action': 'ADJUST_CARE_INDEX',
          'actorUid': actor.uid,
          'actorEmail': actor.email,
          'targetUid': targetUid,
          'reason': trimmedReason,
          'diff': {
            'before': {'careIndex': prevScore},
            'after': {'careIndex': nextScore, 'delta': delta},
          },
          'timestamp': FieldValue.serverTimestamp(),
        });
      });

      return true;
    } catch (e) {
      _errorMessage = e is StateError
          ? e.message
          : 'Failed to adjust Care Index: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Force-release an active 'claimed' quest lock back to 'open'.
  Future<bool> forceReleaseQuest({
    required AdminUserModel actor,
    required String questId,
    String reason = 'Coordinator released abandoned claim lock',
  }) async {
    if (!_verifyStaffAccess(actor)) return false;

    _setLoading(true);
    _errorMessage = null;

    final trimmedReason = reason.trim().isEmpty
        ? 'Coordinator released abandoned claim lock'
        : reason.trim();

    try {
      final questRef = _firestore.collection('quests').doc(questId);
      final auditRef = _firestore.collection('audit_logs').doc();

      await _firestore.runTransaction((tx) async {
        final questSnap = await tx.get(questRef);
        if (!questSnap.exists) throw StateError('Quest no longer exists.');

        final qData = questSnap.data()!;
        if (qData['status'] != 'claimed') {
          throw StateError(
            'Only actively claimed quests can be force-released.',
          );
        }

        final prevClaimerUid = qData['claimedByUid'] as String?;
        final prevClaimerEmail = qData['claimedByEmail'] as String?;

        tx.update(questRef, {
          'status': 'open',
          'claimedByUid': null,
          'claimedByEmail': null,
        });

        tx.set(auditRef, {
          'action': 'FORCE_RELEASE_QUEST',
          'actorUid': actor.uid,
          'actorEmail': actor.email,
          if (prevClaimerUid != null) 'targetUid': prevClaimerUid,
          'questId': questId,
          'reopened': true,
          'reason': trimmedReason,
          'diff': {
            'before': {
              'status': 'claimed',
              'claimedByUid': prevClaimerUid,
              'claimedByEmail': prevClaimerEmail,
            },
            'after': {
              'status': 'open',
              'claimedByUid': null,
              'claimedByEmail': null,
            },
          },
          'timestamp': FieldValue.serverTimestamp(),
        });
      });

      return true;
    } catch (e) {
      _errorMessage = e is StateError
          ? e.message
          : 'Failed to force-release quest: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }
}
