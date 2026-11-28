import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUserModel {
  final String uid;
  final String email;
  final String fullName;
  final String stakeholderType;
  final String role; // 'volunteer' | 'coordinator' | 'admin'
  final int careIndex;
  final int completedQuestsCount;
  final bool isSuspended;
  final DateTime createdAt;

  const AdminUserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    this.stakeholderType = 'student',
    required this.role,
    required this.careIndex,
    required this.completedQuestsCount,
    this.isSuspended = false,
    required this.createdAt,
  });

  factory AdminUserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final rawCreated = data['createdAt'];

    return AdminUserModel(
      uid: doc.id,
      email: (data['email'] ?? '') as String,
      fullName:
          (data['fullName'] ?? _deriveNameFromEmail(data['email'])) as String,
      stakeholderType: (data['stakeholderType'] ?? 'student') as String,
      role: (data['role'] ?? 'volunteer') as String,
      careIndex: (data['careIndex'] as num?)?.toInt() ?? 0,
      completedQuestsCount:
          (data['completedQuestsCount'] as num?)?.toInt() ?? 0,
      isSuspended: (data['isSuspended'] ?? false) as bool,
      createdAt: rawCreated is Timestamp ? rawCreated.toDate() : DateTime.now(),
    );
  }

  static String _deriveNameFromEmail(dynamic rawEmail) {
    final email = (rawEmail ?? '').toString();
    if (!email.contains('@')) return 'Thomasian Volunteer';
    final local = email.split('@').first;
    final parts = local.split('.');
    if (parts.length >= 2) {
      return '${_cap(parts[0])} ${_cap(parts[1])}';
    }
    return _cap(local);
  }

  static String _cap(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  bool get isStaff =>
      (role == 'coordinator' || role == 'admin') && !isSuspended;

  bool get isAdmin => role == 'admin' && !isSuspended;

  int get trustTierLevel {
    if (isSuspended) return 0;
    if (role == 'coordinator' || role == 'admin' || careIndex >= 100) return 3;
    if (careIndex >= 30) return 2;
    return 1;
  }

  String get trustTierLabel {
    if (isSuspended) return 'Tier 0 • Suspended';
    if (role == 'admin') return 'Tier 3 • Campus Admin';
    if (role == 'coordinator') return 'Tier 3 • Coordinator';
    if (careIndex >= 100) return 'Tier 3 • Trusted Caregiver';
    if (careIndex >= 30) return 'Tier 2 • Active Caregiver';
    return 'Tier 1 • Basic Volunteer';
  }

  int get maxConcurrentTasks {
    if (trustTierLevel >= 3) return 3;
    if (trustTierLevel == 2) return 2;
    if (trustTierLevel == 1) return 1;
    return 0;
  }

  bool get canRegisterPets =>
      !isSuspended &&
      (role == 'coordinator' ||
          role == 'admin' ||
          careIndex >= 100 ||
          completedQuestsCount >= 10);
}
