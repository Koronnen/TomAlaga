import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

class PetDetailController {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final SupabaseClient _supabase;

  PetDetailController({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    SupabaseClient? supabase,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _supabase = supabase ?? Supabase.instance.client;

  static const String _photoBucket = 'TomAlaga-public';

  CollectionReference<Map<String, dynamic>> _reviews(String petId) {
    return _firestore.collection('pets').doc(petId).collection('reviews');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchReviews(String petId) {
    return _reviews(petId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchGallery(String petId) {
    return _firestore
        .collection('pets')
        .doc(petId)
        .collection('gallery')
        .snapshots();
  }

  Future<void> addGalleryImage({
    required String petId,
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    if (petId.trim().isEmpty) {
      throw ArgumentError('This cat has no ID.');
    }
    if (imageBytes.isEmpty) {
      throw ArgumentError('The selected image is empty.');
    }

    final user = await _requireActiveAdmin();

    final extension = _extensionOf(fileName);
    final storagePath =
        'pet-gallery/$petId/${DateTime.now().microsecondsSinceEpoch}_${user.uid}.$extension';
    String? uploadedPath;

    try {
      await _supabase.storage.from(_photoBucket).uploadBinary(
            storagePath,
            imageBytes,
            fileOptions: FileOptions(
              contentType: _contentTypeFor(extension),
              upsert: false,
            ),
          );
      uploadedPath = storagePath;

      final imageUrl =
          _supabase.storage.from(_photoBucket).getPublicUrl(storagePath);
      await _firestore
          .collection('pets')
          .doc(petId)
          .collection('gallery')
          .add({
            'imageUrl': imageUrl,
            'storagePath': storagePath,
            'uploadedBy': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (error) {
      if (uploadedPath != null) {
        try {
          final removed =
              await _supabase.storage.from(_photoBucket).remove([uploadedPath]);
          if (removed.isEmpty) {
            throw StateError('Storage did not confirm image cleanup.');
          }
        } catch (cleanupError) {
          throw StateError(
            'Could not save the gallery image: $error. '
            'The uploaded file could not be cleaned up: $cleanupError',
          );
        }
      }
      rethrow;
    }
  }

  Future<void> removeGalleryImage({
    required String petId,
    required String galleryImageId,
  }) async {
    if (petId.trim().isEmpty || galleryImageId.trim().isEmpty) {
      throw ArgumentError('A cat and gallery image are required.');
    }

    await _requireActiveAdmin();

    final imageRef = _firestore
        .collection('pets')
        .doc(petId)
        .collection('gallery')
        .doc(galleryImageId);
    final imageSnapshot = await imageRef.get();
    final imageData = imageSnapshot.data();
    if (!imageSnapshot.exists || imageData == null) {
      throw StateError('This gallery photo has already been removed.');
    }

    final storagePath = _storagePathForGalleryImage(imageData);
    await imageRef.delete();

    if (storagePath == null) return;
    try {
      await _supabase.storage.from(_photoBucket).remove([storagePath]);
    } catch (error) {
      throw StateError(
        'The gallery entry was removed, but its image file could not be '
        'deleted: $error',
      );
    }
  }

  Future<void> removeReview({
    required String petId,
    required String reviewId,
  }) async {
    if (petId.trim().isEmpty || reviewId.trim().isEmpty) {
      throw ArgumentError('A cat and review are required.');
    }

    await _requireActiveAdmin();
    await _reviews(petId).doc(reviewId).delete();
  }

  Future<User> _requireActiveAdmin() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before managing pet gallery content.');
    }

    final profile = await _firestore.collection('users').doc(user.uid).get();
    final userData = profile.data();
    if (userData?['role'] != 'admin' || userData?['isSuspended'] == true) {
      throw StateError('Only an active admin can manage pet gallery content.');
    }
    return user;
  }

  String? _storagePathForGalleryImage(Map<String, dynamic> imageData) {
    final savedPath = imageData['storagePath']?.toString().trim();
    if (savedPath != null && savedPath.isNotEmpty) return savedPath;

    final imageUrl = (imageData['imageUrl'] ?? imageData['url'])
        ?.toString()
        .trim();
    if (imageUrl == null || imageUrl.isEmpty) return null;

    final uri = Uri.tryParse(imageUrl);
    if (uri == null) return null;

    final segments = uri.pathSegments;
    final publicIndex = segments.indexOf('public');
    if (publicIndex < 0 ||
        publicIndex + 2 >= segments.length ||
        segments[publicIndex + 1] != _photoBucket) {
      return null;
    }
    return segments.skip(publicIndex + 2).join('/');
  }

  String _extensionOf(String fileName) {
    final separator = fileName.lastIndexOf('.');
    final extension =
        separator == -1 ? 'jpg' : fileName.substring(separator + 1).toLowerCase();
    if (!const {'jpg', 'jpeg', 'png', 'webp', 'heic'}.contains(extension)) {
      throw ArgumentError('Choose a JPG, PNG, WEBP, or HEIC image.');
    }
    return extension;
  }

  String _contentTypeFor(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }

  Future<void> postReview({
    required String petId,
    required String text,
  }) async {
    final reviewText = text.trim();
    if (reviewText.isEmpty) {
      throw Exception('Write a review before posting.');
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Sign in before posting a review.');
    }

    final displayName = user.displayName?.trim();
    await _reviews(petId).add({
      'uid': user.uid,
      'authorName':
          displayName == null || displayName.isEmpty ? 'Tomasino' : displayName,
      'text': reviewText,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
