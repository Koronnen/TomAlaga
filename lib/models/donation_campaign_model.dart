import 'package:cloud_firestore/cloud_firestore.dart';

import 'payment_platform_account.dart';

class DonationCampaign {
  final String id;
  final String title;
  final String description;
  final List<String> concernedPetIds;
  final String? singlePetPhotoUrl;
  final String? fillerImageUrl;
  final double targetAmount;
  final double currentAmount;
  final DateTime targetDate;
  final String status; // 'active' | 'completed' | 'terminated'
  final bool useDefaultAccounts;
  final List<PaymentPlatformAccount> customAccounts;
  final String createdByUid;
  final DateTime? createdAt;

  const DonationCampaign({
    required this.id,
    required this.title,
    required this.description,
    required this.concernedPetIds,
    this.singlePetPhotoUrl,
    this.fillerImageUrl,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    this.status = 'active',
    this.useDefaultAccounts = true,
    this.customAccounts = const [],
    required this.createdByUid,
    this.createdAt,
  });

  bool get isActive => status == 'active';
  bool get hasSinglePet => concernedPetIds.length == 1;

  /// Shows the concerned pet's photo if exactly 1 pet is linked; otherwise uses the filler image.
  String? get displayImageUrl =>
      hasSinglePet && (singlePetPhotoUrl ?? '').isNotEmpty
      ? singlePetPhotoUrl
      : fillerImageUrl;

  double get progress =>
      targetAmount <= 0 ? 0.0 : (currentAmount / targetAmount).clamp(0.0, 1.0);

  int get daysRemaining {
    final diff = targetDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  factory DonationCampaign.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final rawCustom = (data['customAccounts'] as List<dynamic>?) ?? [];

    return DonationCampaign(
      id: doc.id,
      title: (data['title'] ?? '') as String,
      description: (data['description'] ?? '') as String,
      concernedPetIds: List<String>.from(data['concernedPetIds'] ?? const []),
      singlePetPhotoUrl: data['singlePetPhotoUrl'] as String?,
      fillerImageUrl: data['fillerImageUrl'] as String?,
      targetAmount: (data['targetAmount'] as num?)?.toDouble() ?? 0.0,
      currentAmount: (data['currentAmount'] as num?)?.toDouble() ?? 0.0,
      targetDate:
          (data['targetDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: (data['status'] ?? 'active') as String,
      useDefaultAccounts: (data['useDefaultAccounts'] ?? true) as bool,
      customAccounts: rawCustom
          .map(
            (e) => PaymentPlatformAccount.fromMap(Map<String, dynamic>.from(e)),
          )
          .toList(),
      createdByUid: (data['createdByUid'] ?? '') as String,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'description': description.trim(),
      'concernedPetIds': concernedPetIds,
      'singlePetPhotoUrl': singlePetPhotoUrl,
      'fillerImageUrl': fillerImageUrl,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'targetDate': Timestamp.fromDate(targetDate),
      'status': status,
      'useDefaultAccounts': useDefaultAccounts,
      'customAccounts': customAccounts.map((a) => a.toMap()).toList(),
      'createdByUid': createdByUid,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
