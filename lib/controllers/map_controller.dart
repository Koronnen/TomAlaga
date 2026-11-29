import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/care_index_log_model.dart';
import '../models/map_pin_model.dart';
import '../models/pet_model.dart';
import '../models/sighting_model.dart';
import '../models/user_model.dart';
import 'care_index_controller.dart';
import '../utils/campus_map_landmark_constants.dart';

enum MapLayerFilter { all, bowls, cats }

/// Thrown when the signed-in user is not allowed to perform a map action.
class MapPermissionException implements Exception {
  final String message;
  const MapPermissionException(this.message);

  @override
  String toString() => message;
}

/// Outcome of [MapController.logPetSighting] (the sighting itself always
/// succeeded if this is returned; otherwise an exception is thrown).
class SightingLogResult {
  final bool pointsAwarded;
  final int points;
  final String? pointsError;

  const SightingLogResult({
    this.pointsAwarded = false,
    this.points = 0,
    this.pointsError,
  });
}

class MapController extends ChangeNotifier {
  final FirebaseFirestore _firestore;
  final CareIndexController _careIndexController;

  MapController({
    FirebaseFirestore? firestore,
    CareIndexController? careIndexController,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _careIndexController =
           careIndexController ?? CareIndexController(firestore: firestore);

  MapLayerFilter layerFilter = MapLayerFilter.all;
  String selectedZoneId = 'all';
  PinPlacementMode placementMode = PinPlacementMode.none;
  PinType newPinType = PinType.cat;
  MapPinModel? draftPin;

  bool isLoading = true;
  String? errorMessage;

  List<CampusLandmark> get landmarks => CampusMapLandmarkConstants.ustLandmarks;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _petsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _bowlsSub;
  StreamSubscription<AppUser?>? _userSub;

  /// Live profile of the signed-in user (drives role-based UI).
  AppUser? currentUser;

  /// Only admins and coordinators may delete bowl pins.
  bool get canDeleteBowlPin => currentUser?.isAdminOrCoordinator ?? false;

  final Map<String, PetModel> _verifiedPetsById = {};
  List<MapPinModel> _petPins = [];
  List<MapPinModel> _bowlPins = [];

  List<MapPinModel> get _allPins => [..._bowlPins, ..._petPins];

  List<MapPinModel> get allPins => List.unmodifiable(_allPins);

  List<PetModel> get verifiedPets {
    final list = _verifiedPetsById.values
        .where((p) => p.id != null && p.id!.isNotEmpty)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  List<MapPinModel> get filteredPins {
    return _allPins.where((pin) {
      final matchesLayer = switch (layerFilter) {
        MapLayerFilter.all => true,
        MapLayerFilter.bowls => pin.type == PinType.bowl,
        MapLayerFilter.cats => pin.type == PinType.cat,
      };
      final matchesZone =
          selectedZoneId == 'all' || pin.zoneId == selectedZoneId;
      return matchesLayer && matchesZone;
    }).toList();
  }

  List<MapPinModel> get healthCheckPins {
    return _petPins.where((pin) => pin.needsHealthCheck).toList();
  }

  PetModel? getPetById(String? petId) {
    if (petId == null) return null;
    return _verifiedPetsById[petId];
  }

  void startListening() {
    _petsSub?.cancel();
    _bowlsSub?.cancel();
    _userSub?.cancel();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _userSub = _careIndexController.streamUser(uid).listen(
        (user) {
          currentUser = user;
          notifyListeners();
        },
        onError: (_) {
          currentUser = null;
          notifyListeners();
        },
      );
    }

    _petsSub = _firestore
        .collection('pets')
        .where('verificationStatus', isEqualTo: 'verified')
        .snapshots()
        .listen(
          (snapshot) {
            _verifiedPetsById.clear();
            final nextPetPins = <MapPinModel>[];

            for (final doc in snapshot.docs) {
              final pet = PetModel.fromMap(doc.data(), id: doc.id);
              // Inactive pets stay in the directory but are not shown on the
              // map or offered for sightings / health-check prompts.
              if (pet.isInactive) continue;
              _verifiedPetsById[doc.id] = pet;

              if (pet.mapX == null || pet.mapY == null) continue;

              final (detectedZoneId, detectedZoneName) = MapPinModel.detectZone(
                pet.mapX!,
                pet.mapY!,
              );
              final resolvedZoneId =
                  (pet.zoneId != null && pet.zoneId!.isNotEmpty)
                  ? pet.zoneId!
                  : detectedZoneId;
              final resolvedZoneName =
                  MapPinModel.zones[resolvedZoneId] ?? detectedZoneName;
              final nearestLandmark =
                  _resolveLandmarkName(pet) ??
                  MapPinModel.findNearestLandmark(
                    pet.mapX!,
                    pet.mapY!,
                    landmarks,
                  );

              final lastSeen = pet.lastUpdated ?? pet.createdAt;
              final overdueCheck =
                  lastSeen == null ||
                  DateTime.now().difference(lastSeen).inDays >= 7;

              nextPetPins.add(
                MapPinModel(
                  id: 'pet_${doc.id}',
                  type: PinType.cat,
                  title: pet.name,
                  zoneId: resolvedZoneId,
                  zoneName: resolvedZoneName,
                  nearestLandmark: nearestLandmark,
                  mapX: pet.mapX!,
                  mapY: pet.mapY!,
                  subtitle: pet.location,
                  linkedPetId: doc.id,
                  imageUrl: pet.imageUrl,
                  needsHealthCheck: overdueCheck,
                  updatedAt: lastSeen ?? DateTime.now(),
                ),
              );
            }

            _petPins = nextPetPins;
            isLoading = false;
            errorMessage = null;
            notifyListeners();
          },
          onError: (err) {
            isLoading = false;
            errorMessage = 'Failed to load verified pets: $err';
            notifyListeners();
          },
        );

    _bowlsSub = _firestore
        .collection('map_pins')
        .where('type', isEqualTo: 'bowl')
        .snapshots()
        .listen(
          (snapshot) {
            _bowlPins = snapshot.docs.map((doc) {
              final data = doc.data();
              final updated = data['updatedAt'];
              return MapPinModel.fromBowlMap(
                data,
                id: doc.id,
                landmarks: landmarks,
                updatedAt: updated is Timestamp ? updated.toDate() : null,
              );
            }).toList();
            notifyListeners();
          },
          onError: (err) {
            isLoading = false;
            errorMessage = 'Failed to load feeding stations: $err';
            notifyListeners();
          },
        );
  }

  String? _resolveLandmarkName(PetModel pet) {
    final landmarkId = pet.landmarkId;
    if (landmarkId == null || landmarkId.isEmpty) return null;
    for (final lm in landmarks) {
      if (lm.id == landmarkId) return lm.name;
    }
    return null;
  }

  Future<void> updatePetSighting({
    required String petId,
    required String location,
    required double mapX,
    required double mapY,
    required String zoneId,
    String landmarkId = '',
  }) async {
    await _firestore.collection('pets').doc(petId).update({
      'location': location.trim(),
      'mapX': mapX,
      'mapY': mapY,
      'zoneId': zoneId,
      'landmarkId': landmarkId,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  // Log Sighting
  static const String _photoBucket = 'TomAlaga-public';

  /// Care Index is only awarded when the cat was due for its 7-day check-in,
  /// so repeated sightings of the same cat cannot be farmed for points.
  static const int _checkInDueDays = 7;

  SupabaseClient get _supabase => Supabase.instance.client;

  bool _checkInDue(PetModel pet) {
    final lastSeen = pet.lastUpdated ?? pet.createdAt;
    return lastSeen == null ||
        DateTime.now().difference(lastSeen).inDays >= _checkInDueDays;
  }

  String _extensionOf(String? filename) {
    if (filename == null || !filename.contains('.')) return 'jpg';
    final ext = filename.split('.').last.toLowerCase();
    return ext.isEmpty ? 'jpg' : ext;
  }

  String _contentTypeFor(String ext) {
    switch (ext) {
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

  /// Latest sightings for one cat, newest first.
  /// Needs a composite index: sightings (petId ASC, createdAt DESC).
  Stream<List<SightingModel>> streamRecentSightings(
    String petId, {
    int limit = 5,
  }) {
    return _firestore
        .collection('sightings')
        .where('petId', isEqualTo: petId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(SightingModel.fromFirestore).toList());
  }

  /// 1) Optionally uploads a sighting photo to Supabase Storage.
  /// 2) In ONE Firestore batch: creates the `sightings` document and updates
  ///    pets/{petId} (location, map pin, zone, landmark, lastUpdated and,
  ///    only when a photo was uploaded, imageUrl).
  /// 3) Best effort: awards Care Index points (never rolls the sighting back).
  /// Throws if the upload or the batch fails; an uploaded photo is removed
  /// again if the batch fails.
  Future<SightingLogResult> logPetSighting({
    required PetModel pet,
    required String location,
    required double mapX,
    required double mapY,
    required String zoneId,
    String landmarkId = '',
    String notes = '',
    Uint8List? photoBytes,
    String? photoFileName,
  }) async {
    final petId = pet.id;
    if (petId == null || petId.isEmpty) {
      throw ArgumentError('This cat has no id.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('You must be signed in to log a sighting.');
    }

    // Decide Care Index eligibility BEFORE the write resets lastUpdated.
    final earnsCareIndex = _checkInDue(pet);

    String? photoUrl;
    String? uploadedPath;
    if (photoBytes != null) {
      final ext = _extensionOf(photoFileName);
      final path =
          'sightings/${petId}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _supabase.storage.from(_photoBucket).uploadBinary(
            path,
            photoBytes,
            fileOptions: FileOptions(
              contentType: _contentTypeFor(ext),
              upsert: false,
            ),
          );
      uploadedPath = path;
      photoUrl = _supabase.storage.from(_photoBucket).getPublicUrl(path);
    }

    try {
      final sighting = SightingModel(
        petId: petId,
        petName: pet.name,
        location: location,
        mapX: mapX,
        mapY: mapY,
        zoneId: zoneId,
        landmarkId: landmarkId,
        notes: notes,
        photoUrl: photoUrl,
        reportedBy: user.uid,
        reportedByEmail: user.email ?? '',
      );

      final batch = _firestore.batch();
      batch.set(_firestore.collection('sightings').doc(), sighting.toMap());
      batch.update(_firestore.collection('pets').doc(petId), {
        'location': location.trim(),
        'mapX': mapX,
        'mapY': mapY,
        'zoneId': zoneId,
        'landmarkId': landmarkId,
        'lastUpdated': FieldValue.serverTimestamp(),
        if (photoUrl != null) 'imageUrl': photoUrl,
      });
      await batch.commit();
    } catch (e) {
      if (uploadedPath != null) {
        try {
          await _supabase.storage.from(_photoBucket).remove([uploadedPath]);
        } catch (_) {
        }
      }
      rethrow;
    }

    if (!earnsCareIndex) return const SightingLogResult();

    const activity = CareActivityType.healthCheck;
    try {
      await _careIndexController.awardPoints(
        uid: user.uid,
        activity: activity,
        description: 'Sighting: ${pet.name}',
      );
      return SightingLogResult(
        pointsAwarded: true,
        points: activity.defaultPoints,
      );
    } catch (e) {
      return SightingLogResult(pointsError: e.toString());
    }
  }

  Future<void> addBowlStation({
    required double x,
    required double y,
    required String title,
    required String notes,
    required String updatedBy,
  }) async {
    final (zoneId, zoneName) = MapPinModel.detectZone(x, y);
    await _firestore.collection('map_pins').add({
      'type': PinType.bowl.name,
      'title': title.trim().isEmpty ? 'Feeding Station' : title.trim(),
      'zone': zoneName,
      'zoneId': zoneId,
      'mapX': x,
      'mapY': y,
      'notes': notes.trim(),
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    placementMode = PinPlacementMode.none;
    draftPin = null;
    notifyListeners();
  }

  /// Deletes a bowl pin (and its stored photo, if it has one).
  ///
  /// Only an admin or a coordinator may do this. The role is re-read from
  /// Firestore (not from the cached [currentUser]) before deleting, and
  /// firestore.rules enforces the same restriction on the backend.
  /// Throws [MapPermissionException] / [StateError] / [FirebaseException].
  Future<void> deleteBowlPin(String pinId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const MapPermissionException(
        'You must be signed in to delete a bowl pin.',
      );
    }

    final userDoc = await _firestore.collection('users').doc(uid).get();
    final userData = userDoc.data();
    final actor = (userDoc.exists && userData != null)
        ? AppUser.fromMap({...userData, 'uid': userDoc.id})
        : null;
    if (actor == null || !actor.isAdminOrCoordinator) {
      throw const MapPermissionException(
        'Only admins and coordinators can delete bowl pins.',
      );
    }

    final ref = _firestore.collection('map_pins').doc(pinId);
    final snapshot = await ref.get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) {
      throw StateError('This bowl pin no longer exists.');
    }
    if (data['type'] != PinType.bowl.name) {
      throw StateError('Only bowl pins can be deleted here.');
    }

    await ref.delete();

    // Best effort: the pin is already gone, so a storage failure is ignored.
    await _removeBowlImage(data);
  }

  Future<void> _removeBowlImage(Map<String, dynamic> data) async {
    final url = (data['imageUrl'] ?? data['photoUrl'] ?? '').toString();
    if (url.isEmpty) return;
    const marker = '/$_photoBucket/';
    final index = url.indexOf(marker);
    if (index < 0) return;
    final path = Uri.decodeComponent(
      url.substring(index + marker.length).split('?').first,
    );
    if (path.isEmpty) return;
    try {
      await _supabase.storage.from(_photoBucket).remove([path]);
    } catch (_) {}
  }

  void setLayerFilter(MapLayerFilter filter) {
    layerFilter = filter;
    notifyListeners();
  }

  void setZoneFilter(String zoneId) {
    selectedZoneId = zoneId;
    notifyListeners();
  }

  void togglePlacementMode({PinType? type}) {
    if (type != null) newPinType = type;
    if (placementMode == PinPlacementMode.none) {
      placementMode = PinPlacementMode.centerPin;
    } else {
      placementMode = PinPlacementMode.none;
      draftPin = null;
    }
    notifyListeners();
  }

  void setPlacementMode(PinPlacementMode mode) {
    placementMode = mode;
    if (mode != PinPlacementMode.tapToPin) {
      draftPin = null;
    }
    notifyListeners();
  }

  void updateDraftCoordinate(double x, double y) {
    final (zoneId, zoneName) = MapPinModel.detectZone(x, y);
    final landmark = MapPinModel.findNearestLandmark(x, y, landmarks);
    draftPin = MapPinModel(
      id: 'draft',
      type: newPinType,
      title: '',
      zoneId: zoneId,
      zoneName: zoneName,
      nearestLandmark: landmark,
      mapX: x,
      mapY: y,
      subtitle: '',
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _petsSub?.cancel();
    _bowlsSub?.cancel();
    _userSub?.cancel();
    super.dispose();
  }
}