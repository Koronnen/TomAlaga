import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/care_index_log_model.dart';
import '../models/admin_user_model.dart';
import '../models/care_index_model.dart';
import '../models/donation_campaign_model.dart';
import '../models/donation_model.dart';
import '../models/payment_platform_account.dart';

class DonationController extends ChangeNotifier {
  static const String storageBucket = 'TomAlaga-public';

  final FirebaseFirestore _firestore;
  final SupabaseClient _supabase;

  bool _isLoading = false;
  String? _errorMessage;

  DonationController({FirebaseFirestore? firestore, SupabaseClient? supabase})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _supabase = supabase ?? Supabase.instance.client;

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

  // ===========================================================================
  // STREAMS
  // ===========================================================================

  Stream<List<DonationCampaign>> watchActiveCampaigns() {
    return _firestore
        .collection('donation_campaigns')
        .where('status', isEqualTo: 'active')
        .orderBy('targetDate')
        .snapshots()
        .map((s) => s.docs.map(DonationCampaign.fromFirestore).toList());
  }

  Stream<List<DonationCampaign>> watchAllCampaigns() {
    return _firestore
        .collection('donation_campaigns')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(DonationCampaign.fromFirestore).toList());
  }

  Stream<List<PaymentPlatformAccount>> watchDefaultAccounts() {
    return _firestore
        .collection('donation_accounts')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (s) => s.docs
              .map((d) => PaymentPlatformAccount.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  Stream<List<DonationRecord>> watchPendingDonations() {
    return _firestore
        .collection('donations')
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((s) => s.docs.map(DonationRecord.fromFirestore).toList());
  }

  // ===========================================================================
  // STORAGE HELPER (Supabase)
  // ===========================================================================

  Future<String> uploadDonationImage({
    required XFile file,
    required String folder,
  }) async {
    final ext = _extensionOf(file.name);
    final path =
        '$folder/${DateTime.now().millisecondsSinceEpoch}_${file.hashCode}.$ext';

    await _supabase.storage
        .from(storageBucket)
        .uploadBinary(
          path,
          await file.readAsBytes(),
          fileOptions: FileOptions(
            contentType: _contentTypeFor(ext),
            upsert: true,
          ),
        );

    return _supabase.storage.from(storageBucket).getPublicUrl(path);
  }

  String _extensionOf(String filename) {
    if (!filename.contains('.')) return 'jpg';
    final extension = filename.split('.').last.toLowerCase();
    return extension.isEmpty ? 'jpg' : extension;
  }

  String _contentTypeFor(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }

  // ===========================================================================
  // USER ACTION: SUBMIT DONATION PROOF
  // ===========================================================================

  Future<bool> submitDonationProof({
    required String donorUid,
    required String donorEmail,
    required String donorName,
    DonationCampaign? campaign, // null = Voluntary Donation
    required PaymentPlatformAccount selectedPlatform,
    required double claimedAmount,
    String? referenceNumber,
    required XFile receiptFile,
  }) async {
    if (claimedAmount <= 0) {
      _errorMessage = 'Please enter a valid donation amount.';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      final receiptUrl = await uploadDonationImage(
        file: receiptFile,
        folder: 'donation_receipts',
      );

      final docRef = _firestore.collection('donations').doc();
      final record = DonationRecord(
        id: docRef.id,
        donorUid: donorUid,
        donorEmail: donorEmail,
        donorName: donorName,
        type: campaign != null ? 'campaign' : 'voluntary',
        campaignId: campaign?.id,
        campaignTitle: campaign?.title,
        platformName: selectedPlatform.platformName,
        accountNumber: selectedPlatform.accountNumber,
        claimedAmount: claimedAmount,
        referenceNumber: referenceNumber?.trim().isEmpty == true
            ? null
            : referenceNumber?.trim(),
        receiptImageUrl: receiptUrl,
        status: 'pending',
      );

      await docRef.set(record.toMap());
      return true;
    } catch (e) {
      _errorMessage = 'Failed to submit donation proof: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ===========================================================================
  // ADMIN / COORDINATOR: DEFAULT ACCOUNTS & CAMPAIGN MANAGEMENT
  // ===========================================================================

  bool _verifyStaff(AdminUserModel actor) {
    if (actor.isSuspended || !actor.isStaff) {
      _errorMessage = 'Coordinator or admin privileges required.';
      notifyListeners();
      return false;
    }
    return true;
  }

  Future<bool> saveDefaultAccount({
    required AdminUserModel actor,
    String? existingId,
    required String platformName,
    required String accountName,
    required String accountNumber,
    XFile? newQrFile,
    String? existingQrUrl,
  }) async {
    if (!_verifyStaff(actor)) return false;

    _setLoading(true);
    _errorMessage = null;

    try {
      String? qrUrl = existingQrUrl;
      if (newQrFile != null) {
        qrUrl = await uploadDonationImage(
          file: newQrFile,
          folder: 'donation_qrs',
        );
      }

      final col = _firestore.collection('donation_accounts');
      final docRef = existingId != null ? col.doc(existingId) : col.doc();

      final account = PaymentPlatformAccount(
        id: docRef.id,
        platformName: platformName,
        accountName: accountName,
        accountNumber: accountNumber,
        qrImageUrl: qrUrl,
        isActive: true,
      );

      await docRef.set(account.toMap(), SetOptions(merge: true));
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save payment platform: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> deactivateDefaultAccount({
    required AdminUserModel actor,
    required String accountId,
  }) async {
    if (!_verifyStaff(actor)) return false;
    try {
      await _firestore.collection('donation_accounts').doc(accountId).update({
        'isActive': false,
      });
      return true;
    } catch (e) {
      _errorMessage = 'Failed to remove payment platform: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveCampaign({
    required AdminUserModel actor,
    String? existingCampaignId,
    required String title,
    required String description,
    required List<String> concernedPetIds,
    String? singlePetPhotoUrl,
    XFile? fillerImageFile,
    String? existingFillerImageUrl,
    required double targetAmount,
    required DateTime targetDate,
    required bool useDefaultAccounts,
    required List<PaymentPlatformAccount> customAccounts,
  }) async {
    if (!_verifyStaff(actor)) return false;

    _setLoading(true);
    _errorMessage = null;

    try {
      String? fillerUrl = existingFillerImageUrl;
      if (fillerImageFile != null) {
        fillerUrl = await uploadDonationImage(
          file: fillerImageFile,
          folder: 'campaign_covers',
        );
      }

      final col = _firestore.collection('donation_campaigns');
      final docRef = existingCampaignId != null
          ? col.doc(existingCampaignId)
          : col.doc();

      final payload = <String, dynamic>{
        'title': title.trim(),
        'description': description.trim(),
        'concernedPetIds': concernedPetIds,
        'singlePetPhotoUrl': concernedPetIds.length == 1
            ? singlePetPhotoUrl
            : null,
        'fillerImageUrl': fillerUrl,
        'targetAmount': targetAmount,
        'targetDate': Timestamp.fromDate(targetDate),
        'useDefaultAccounts': useDefaultAccounts,
        'customAccounts': customAccounts.map((a) => a.toMap()).toList(),
      };

      if (existingCampaignId == null) {
        payload['currentAmount'] = 0.0;
        payload['status'] = 'active';
        payload['createdByUid'] = actor.uid;
        payload['createdAt'] = FieldValue.serverTimestamp();
        await docRef.set(payload);
      } else {
        await docRef.update(payload);
      }

      return true;
    } catch (e) {
      _errorMessage = 'Failed to save campaign: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> terminateCampaign({
    required AdminUserModel actor,
    required String campaignId,
    String reason = 'Campaign ended early by coordinator/admin',
  }) async {
    if (!_verifyStaff(actor)) return false;

    _setLoading(true);
    _errorMessage = null;

    try {
      final campRef = _firestore
          .collection('donation_campaigns')
          .doc(campaignId);
      final auditRef = _firestore.collection('audit_logs').doc();

      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(campRef);
        if (!snap.exists) throw StateError('Campaign not found.');

        final prevStatus = (snap.data()?['status'] ?? 'active') as String;
        if (prevStatus == 'terminated') return;

        tx.update(campRef, {'status': 'terminated'});
        tx.set(auditRef, {
          'action': 'TERMINATE_DONATION_CAMPAIGN',
          'actorUid': actor.uid,
          'actorEmail': actor.email,
          'campaignId': campaignId,
          'reason': reason,
          'diff': {
            'before': {'status': prevStatus},
            'after': {'status': 'terminated'},
          },
          'timestamp': FieldValue.serverTimestamp(),
        });
      });

      return true;
    } catch (e) {
      _errorMessage = 'Failed to terminate campaign: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ===========================================================================
  // ADMIN / COORDINATOR: ATOMIC DONATION VERIFICATION
  // ===========================================================================

  Future<bool> reviewDonation({
    required AdminUserModel actor,
    required DonationRecord donation,
    required DonationReviewOutcome outcome,
    double? correctedAmount,
    String? note,
  }) async {
    if (!_verifyStaff(actor)) return false;

    if (outcome == DonationReviewOutcome.incorrectAmount &&
        (correctedAmount == null || correctedAmount <= 0)) {
      _errorMessage = 'Enter the actual verified donation amount (> ₱0).';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      final donationRef = _firestore.collection('donations').doc(donation.id);
      final userRef = _firestore.collection('users').doc(donation.donorUid);
      final auditRef = _firestore.collection('audit_logs').doc();
      final campaignRef = donation.isCampaign
          ? _firestore.collection('donation_campaigns').doc(donation.campaignId)
          : null;

      await _firestore.runTransaction((tx) async {
        final donSnap = await tx.get(donationRef);
        if (!donSnap.exists) throw StateError('Donation record not found.');
        if (donSnap.data()?['status'] != 'pending') {
          throw StateError('This donation has already been reviewed.');
        }

        final userSnap = await tx.get(userRef);
        final prevCareIndex =
            (userSnap.data()?['careIndex'] as num?)?.toInt() ?? 0;

        DocumentSnapshot<Map<String, dynamic>>? campSnap;
        if (campaignRef != null) {
          campSnap = await tx.get(campaignRef);
        }

        late String nextStatus;
        late double actualAmount;
        late int pointsDelta;
        late String auditAction;

        switch (outcome) {
          case DonationReviewOutcome.verified:
            nextStatus = 'verified';
            actualAmount = donation.claimedAmount;
            pointsDelta = CareIndex.shiftCompleted;
            auditAction = 'VERIFY_DONATION';
            break;

          case DonationReviewOutcome.incorrectAmount:
            nextStatus = 'adjusted';
            actualAmount = correctedAmount!;
            pointsDelta = CareIndex.shiftCompleted;
            auditAction = 'ADJUST_AND_VERIFY_DONATION';
            break;

          case DonationReviewOutcome.falseDonation:
            nextStatus = 'false_donation';
            actualAmount = 0.0;
            pointsDelta = -CareIndex.invalidProofPenalty;
            auditAction = 'REJECT_FALSE_DONATION';
            break;
        }

        final nextCareIndex = (prevCareIndex + pointsDelta).clamp(0, 999999);

        // 1. Update donation proof status
        tx.update(donationRef, {
          'status': nextStatus,
          'verifiedAmount': actualAmount,
          'pointsDelta': pointsDelta,
          'reviewNote': note?.trim(),
          'reviewedByUid': actor.uid,
          'reviewedAt': FieldValue.serverTimestamp(),
        });

        // 2. Update donor Care Index (clamped at 0 floor)
        if (userSnap.exists) {
          tx.update(userRef, {'careIndex': nextCareIndex});

          final actualDelta = nextCareIndex - prevCareIndex;
          if (actualDelta != 0) {
            final label = donation.isCampaign
                ? (donation.campaignTitle ?? 'Campaign donation')
                : 'Voluntary donation';
            final log = CareIndexLog(
              uid: donation.donorUid,
              activityType: CareActivityType.donation,
              points: actualDelta,
              description: outcome == DonationReviewOutcome.falseDonation
                  ? 'Rejected donation: $label'
                  : '$label (₱${actualAmount.toStringAsFixed(0)})',
            );
            tx.set(userRef.collection('care_index_logs').doc(), log.toMap());
          }
        }

        // 3. Increment campaign progress if valid campaign donation
        if (campaignRef != null &&
            campSnap != null &&
            campSnap.exists &&
            actualAmount > 0) {
          final campData = campSnap.data()!;
          final prevRaised =
              (campData['currentAmount'] as num?)?.toDouble() ?? 0.0;
          final target = (campData['targetAmount'] as num?)?.toDouble() ?? 0.0;
          final nextRaised = prevRaised + actualAmount;
          final currentStatus = (campData['status'] ?? 'active') as String;

          tx.update(campaignRef, {
            'currentAmount': nextRaised,
            if (currentStatus == 'active' && target > 0 && nextRaised >= target)
              'status': 'completed',
          });
        }

        // 4. Write audit log
        tx.set(auditRef, {
          'action': auditAction,
          'actorUid': actor.uid,
          'actorEmail': actor.email,
          'targetUid': donation.donorUid,
          'donationId': donation.id,
          if (donation.campaignId != null) 'campaignId': donation.campaignId,
          'reason': (note ?? '').trim().isNotEmpty
              ? note!.trim()
              : '$auditAction (₱${actualAmount.toStringAsFixed(2)})',
          'diff': {
            'before': {
              'status': 'pending',
              'claimedAmount': donation.claimedAmount,
              'careIndex': prevCareIndex,
            },
            'after': {
              'status': nextStatus,
              'verifiedAmount': actualAmount,
              'careIndex': nextCareIndex,
              'pointsDelta': pointsDelta,
            },
          },
          'timestamp': FieldValue.serverTimestamp(),
        });
      });

      return true;
    } catch (e) {
      _errorMessage = e is StateError ? e.message : 'Verification failed: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }
}
