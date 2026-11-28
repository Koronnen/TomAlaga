import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PetDetailController {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PetDetailController({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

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
