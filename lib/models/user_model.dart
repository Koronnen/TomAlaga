import 'package:cloud_firestore/cloud_firestore.dart';
import 'care_points.dart';

enum TrustTier {
  suspended('Suspended', 0),
  verifiedVolunteer('Verified Volunteer', 0),
  activeCaregiver('Active Caregiver', CarePoints.activeTierThreshold),
  trustedCaregiver('Trusted Caregiver', CarePoints.trustedTierThreshold);

  final String label;
  final int minPoints;
  const TrustTier(this.label, this.minPoints);
}

class AppUser {
  // Care Index thresholds. Change these in one place to retune privileges.
  static const int volunteerThreshold = 20;
  static const int caretakerThreshold = 50; // display tier only (no pet privileges)
  static const int guardianThreshold = 100; // unlocks registering/editing pets

  final String uid;
  final String email;
  final String role;
  final bool isSuspended;
  final int completedQuestsCount;
  final int careIndex;

  AppUser({
    required this.uid,
    required this.email,
    this.role = 'volunteer',
    this.isSuspended = false,
    this.completedQuestsCount = 0,
    this.careIndex = 0,
  });

  bool get isStaff => role == 'coordinator' || role == 'admin';

  /// Care Index required to register and edit pets (and change their status).
  /// Keep in sync with canManagePets() in firestore.rules.
  static const int petEditCareIndexThreshold = guardianThreshold; // 100

  /// Admin/coordinator (not suspended). Can delete bowl pins.
  bool get isAdminOrCoordinator => !isSuspended && isStaff;

  /// Admin, coordinator, or caregiver with careIndex >= 100 (not suspended).
  /// Can register pets, edit pet info and toggle `active` / `inactive`.
  bool get canManagePets =>
      !isSuspended &&
      (isAdminOrCoordinator || careIndex >= petEditCareIndexThreshold);

  TrustTier get trustTier {
    if (isSuspended) return TrustTier.suspended;
    if (isStaff || careIndex >= CarePoints.trustedTierThreshold) {
      return TrustTier.trustedCaregiver;
    }
    if (careIndex >= CarePoints.activeTierThreshold) {
      return TrustTier.activeCaregiver;
    }
    return TrustTier.verifiedVolunteer;
  }

  bool get canParticipate => !isSuspended;

  bool get canEditPetDetails =>
      !isSuspended && trustTier.index >= TrustTier.activeCaregiver.index;

  bool get canRegisterPets => canManagePets;

  bool get canApplyForAdoption =>
      !isSuspended && trustTier == TrustTier.trustedCaregiver;

  int get maxConcurrentTasks =>
      trustTier.index >= TrustTier.activeCaregiver.index ? 2 : 1;

  int get pointsToNextTier {
    if (isSuspended || isStaff) return 0;
    if (careIndex < CarePoints.activeTierThreshold) {
      return CarePoints.activeTierThreshold - careIndex;
    }
    if (careIndex < CarePoints.trustedTierThreshold) {
      return CarePoints.trustedTierThreshold - careIndex;
    }
    return 0;
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'role': role,
      'isSuspended': isSuspended,
      'completedQuestsCount': completedQuestsCount,
      'careIndex': careIndex,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['uid']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: map['role']?.toString() ?? 'volunteer',
      isSuspended: map['isSuspended'] == true,
      completedQuestsCount:
          (map['completedQuestsCount'] as num?)?.toInt() ?? 0,
      careIndex: (map['careIndex'] as num?)?.toInt() ?? 0,
    );
  }

  // ---- Care Index privileges ----

  /// Same rule as [canManagePets]: registering new pets to the catalog.
  bool get canAddPets => canManagePets;

  String get careTier {
    if (careIndex >= guardianThreshold) return 'Guardian';
    if (careIndex >= caretakerThreshold) return 'Caretaker';
    if (careIndex >= volunteerThreshold) return 'Volunteer';
    return 'Newcomer';
  }

  /// Name of the next tier, or null when already at the top.
  String? get nextTier {
    if (careIndex >= guardianThreshold) return null;
    if (careIndex >= caretakerThreshold) return 'Guardian';
    if (careIndex >= volunteerThreshold) return 'Caretaker';
    return 'Volunteer';
  }

  List<String> get unlockedPrivileges {
    final list = <String>[
      'View campus pets',
      'Complete quests and shifts',
      'Log sightings and update map pins',
    ];
    if (canManagePets) {
      list.add('Register and edit campus pets');
    }
    return list;
  }
}