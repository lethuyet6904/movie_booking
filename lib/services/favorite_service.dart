import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoriteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  CollectionReference get _favoritesRef {
    if (_userId == null) throw Exception('User not logged in');
    return _firestore.collection('users').doc(_userId).collection('favorites');
  }

  // Thêm phim vào yêu thích
  Future<bool> addFavorite({
    required int movieId,
    required String title,
    required String posterUrl,
    required double rating,
    required String releaseYear,
  }) async {
    try {
      if (_userId == null) return false;

      await _favoritesRef.doc(movieId.toString()).set({
        'movieId': movieId,
        'title': title,
        'posterUrl': posterUrl,
        'rating': rating,
        'releaseYear': releaseYear,
        'addedAt': FieldValue.serverTimestamp(),
      });
      
      return true;
    } catch (e) {
      print('Add favorite error: $e');
      return false;
    }
  }

  // Xóa khỏi yêu thích
  Future<bool> removeFavorite(int movieId) async {
    try {
      if (_userId == null) return false;

      await _favoritesRef.doc(movieId.toString()).delete();
      
      print('Removed from favorites: $movieId');
      return true;
    } catch (e) {
      print('Remove favorite error: $e');
      return false;
    }
  }

  // Kiểm tra phim có trong yêu thích không
  Future<bool> isFavorite(int movieId) async {
    try {
      if (_userId == null) return false;

      final doc = await _favoritesRef.doc(movieId.toString()).get();
      return doc.exists;
    } catch (e) {
      print('Check favorite error: $e');
      return false;
    }
  }

  // Lấy danh sách phim yêu thích
  Future<List<Map<String, dynamic>>> getFavorites() async {
    try {
      if (_userId == null) return [];

      final snapshot = await _favoritesRef
          .orderBy('addedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('Get favorites error: $e');
      return [];
    }
  }

  // Đếm số phim yêu thích
  Future<int> getFavoritesCount() async {
    try {
      if (_userId == null) return 0;

      final snapshot = await _favoritesRef.get();
      return snapshot.docs.length;
    } catch (e) {
      print('Get favorites count error: $e');
      return 0;
    }
  }

  // Stream real-time
  Stream<List<Map<String, dynamic>>> favoritesStream() {
    if (_userId == null) return Stream.value([]);

    return _favoritesRef
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => doc.data() as Map<String, dynamic>)
            .toList());
  }

  // Toggle favorite (thêm/xóa)
  Future<bool> toggleFavorite({
    required int movieId,
    required String title,
    required String posterUrl,
    required double rating,
    required String releaseYear,
  }) async {
    final isFav = await isFavorite(movieId);
    
    if (isFav) {
      return await removeFavorite(movieId);
    } else {
      return await addFavorite(
        movieId: movieId,
        title: title,
        posterUrl: posterUrl,
        rating: rating,
        releaseYear: releaseYear,
      );
    }
  }
}