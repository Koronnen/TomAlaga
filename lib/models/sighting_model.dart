import 'package:cloud_firestore/cloud_firestore.dart';

class SightingModel {
  final String? id;
  final String petId;
  final String petName;
  final String location;
  final double mapX; // normalized 0.0-1.0
  final double mapY; // normalized 0.0-1.0
  final String? zoneId;
  final String? landmarkId;
  final String notes;
  final String? photoUrl;
  final String reportedBy; // Firebase uid
  final String reportedByEmail;
  final DateTime? createdAt; // null while the server timestamp is pending

  const SightingModel({
    this.id,
    required this.petId,
    required this.petName,
    this.location = '',
    required this.mapX,
    required this.mapY,
    this.zoneId,
    this.landmarkId,
    this.notes = '',
    this.photoUrl,
    required this.reportedBy,
    this.reportedByEmail = '',
    this.createdAt,
  });

  bool get hasPhoto => photoUrl != null && photoUrl!.isNotEmpty;

  factory SightingModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final created = map['createdAt'];
    final photo = map['photoUrl']?.toString();
    return SightingModel(
      id: id,
      petId: (map['petId'] ?? '').toString(),
      petName: (map['petName'] ?? '').toString(),
      location: (map['location'] ?? '').toString(),
      mapX: (map['mapX'] as num?)?.toDouble() ?? 0.0,
      mapY: (map['mapY'] as num?)?.toDouble() ?? 0.0,
      zoneId: map['zoneId']?.toString(),
      landmarkId: map['landmarkId']?.toString(),
      notes: (map['notes'] ?? '').toString(),
      photoUrl: (photo == null || photo.isEmpty) ? null : photo,
      reportedBy: (map['reportedBy'] ?? '').toString(),
      reportedByEmail: (map['reportedByEmail'] ?? '').toString(),
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  factory SightingModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    return SightingModel.fromMap(doc.data() ?? {}, id: doc.id);
  }

  /// Optional fields (zoneId, landmarkId, photoUrl, empty notes/location)
  /// are omitted when empty so they match the Firestore rules.
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'petId': petId,
      'petName': petName,
      'mapX': mapX,
      'mapY': mapY,
      'reportedBy': reportedBy,
      'reportedByEmail': reportedByEmail,
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (location.trim().isNotEmpty) map['location'] = location.trim();
    if (zoneId != null && zoneId!.isNotEmpty) map['zoneId'] = zoneId;
    if (landmarkId != null && landmarkId!.isNotEmpty) {
      map['landmarkId'] = landmarkId;
    }
    if (notes.trim().isNotEmpty) map['notes'] = notes.trim();
    if (hasPhoto) map['photoUrl'] = photoUrl;
    return map;
  }
}