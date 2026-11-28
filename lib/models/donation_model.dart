import 'package:cloud_firestore/cloud_firestore.dart';

enum DonationReviewOutcome { verified, incorrectAmount, falseDonation }

class DonationRecord {
  final String id;
  final String donorUid;
  final String donorEmail;
  final String donorName;
  final String type; // 'campaign' | 'voluntary'
  final String? campaignId;
  final String? campaignTitle;
  final String platformName;
  final String accountNumber;
  final double claimedAmount;
  final double? verifiedAmount;
  final String? referenceNumber;
  final String receiptImageUrl;
  final String status; // 'pending' | 'verified' | 'adjusted' | 'false_donation'
  final int pointsDelta;
  final String? reviewNote;
  final String? reviewedByUid;
  final DateTime? createdAt;
  final DateTime? reviewedAt;

  const DonationRecord({
    required this.id,
    required this.donorUid,
    required this.donorEmail,
    required this.donorName,
    required this.type,
    this.campaignId,
    this.campaignTitle,
    required this.platformName,
    required this.accountNumber,
    required this.claimedAmount,
    this.verifiedAmount,
    this.referenceNumber,
    required this.receiptImageUrl,
    this.status = 'pending',
    this.pointsDelta = 0,
    this.reviewNote,
    this.reviewedByUid,
    this.createdAt,
    this.reviewedAt,
  });

  bool get isCampaign => type == 'campaign' && (campaignId ?? '').isNotEmpty;
  bool get isPending => status == 'pending';

  factory DonationRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return DonationRecord(
      id: doc.id,
      donorUid: (data['donorUid'] ?? '') as String,
      donorEmail: (data['donorEmail'] ?? '') as String,
      donorName: (data['donorName'] ?? 'Thomasian Volunteer') as String,
      type: (data['type'] ?? 'voluntary') as String,
      campaignId: data['campaignId'] as String?,
      campaignTitle: data['campaignTitle'] as String?,
      platformName: (data['platformName'] ?? '') as String,
      accountNumber: (data['accountNumber'] ?? '') as String,
      claimedAmount: (data['claimedAmount'] as num?)?.toDouble() ?? 0.0,
      verifiedAmount: (data['verifiedAmount'] as num?)?.toDouble(),
      referenceNumber: data['referenceNumber'] as String?,
      receiptImageUrl: (data['receiptImageUrl'] ?? '') as String,
      status: (data['status'] ?? 'pending') as String,
      pointsDelta: (data['pointsDelta'] as num?)?.toInt() ?? 0,
      reviewNote: data['reviewNote'] as String?,
      reviewedByUid: data['reviewedByUid'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'donorUid': donorUid,
      'donorEmail': donorEmail,
      'donorName': donorName,
      'type': type,
      'campaignId': campaignId,
      'campaignTitle': campaignTitle,
      'platformName': platformName,
      'accountNumber': accountNumber,
      'claimedAmount': claimedAmount,
      'verifiedAmount': verifiedAmount,
      'referenceNumber': referenceNumber,
      'receiptImageUrl': receiptImageUrl,
      'status': status,
      'pointsDelta': pointsDelta,
      'reviewNote': reviewNote,
      'reviewedByUid': reviewedByUid,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
    };
  }
}
