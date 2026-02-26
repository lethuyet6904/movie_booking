import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SeatSyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  // Tạo unique key cho showtime
  String _generateShowtimeKey({
    required String cinema,
    required String date,
    required String time,
  }) {
    // Loại bỏ ký tự đặc biệt, chỉ giữ chữ và số
    final cleanCinema = cinema.replaceAll(RegExp(r'[^\w]'), '');
    final cleanDate = date.replaceAll('/', '-');
    final cleanTime = time.replaceAll(':', '-');
    return '${cleanCinema}_${cleanDate}_${cleanTime}';
  }

  CollectionReference _getOccupiedSeatsRef({
    required String cinema,
    required String date,
    required String time,
  }) {
    final showtimeKey = _generateShowtimeKey(
      cinema: cinema,
      date: date,
      time: time,
    );
    return _firestore
        .collection('showtimes')
        .doc(showtimeKey)
        .collection('occupied_seats');
  }

  // Lấy danh sách ghế đã đặt (one-time read)
  Future<List<String>> getOccupiedSeats({
    required String cinema,
    required String date,
    required String time,
  }) async {
    try {
      final snapshot = await _getOccupiedSeatsRef(
        cinema: cinema,
        date: date,
        time: time,
      ).get();

      final occupiedSeats = snapshot.docs.map((doc) => doc.id).toList();
      print('Occupied seats: $occupiedSeats');
      return occupiedSeats;
    } catch (e) {
      print('Error getting occupied seats: $e');
      return [];
    }
  }

  Stream<List<String>> watchOccupiedSeats({
    required String cinema,
    required String date,
    required String time,
  }) {
    try {
      return _getOccupiedSeatsRef(
        cinema: cinema,
        date: date,
        time: time,
      ).snapshots().map((snapshot) {
        final seats = snapshot.docs.map((doc) => doc.id).toList();
        print('Real-time update: ${seats.length} seats occupied');
        return seats;
      });
    } catch (e) {
      print('Error watching occupied seats: $e');
      return Stream.value([]);
    }
  }

  Future<bool> markSeatsAsOccupied({
    required String cinema,
    required String date,
    required String time,
    required List<String> seatIds,
    required String bookingId,
  }) async {
    try {
      if (_userId == null) {
        print('User not logged in');
        return false;
      }

      final batch = _firestore.batch();
      final occupiedSeatsRef = _getOccupiedSeatsRef(
        cinema: cinema,
        date: date,
        time: time,
      );

      for (final seatId in seatIds) {
        final seatDoc = occupiedSeatsRef.doc(seatId);
        batch.set(seatDoc, {
          'bookedBy': _userId,
          'bookedAt': FieldValue.serverTimestamp(),
          'bookingId': bookingId,
        });
      }

      await batch.commit();
      print('Marked ${seatIds.length} seats as occupied');
      return true;
    } catch (e) {
      print('Error marking seats as occupied: $e');
      return false;
    }
  }

  Future<bool> releaseSeats({
    required String cinema,
    required String date,
    required String time,
    required List<String> seatIds,
  }) async {
    try {
      final batch = _firestore.batch();
      final occupiedSeatsRef = _getOccupiedSeatsRef(
        cinema: cinema,
        date: date,
        time: time,
      );

      for (final seatId in seatIds) {
        final seatDoc = occupiedSeatsRef.doc(seatId);
        batch.delete(seatDoc);
      }

      await batch.commit();
      print('Released ${seatIds.length} seats');
      return true;
    } catch (e) {
      print('Error releasing seats: $e');
      return false;
    }
  }

  Future<bool> isSeatOccupiedByOthers({
    required String cinema,
    required String date,
    required String time,
    required String seatId,
  }) async {
    try {
      if (_userId == null) return false;

      final doc = await _getOccupiedSeatsRef(
        cinema: cinema,
        date: date,
        time: time,
      ).doc(seatId).get();

      if (!doc.exists) return false;

      final data = doc.data() as Map<String, dynamic>?;
      final bookedBy = data?['bookedBy'] as String?;
      return bookedBy != null && bookedBy != _userId;
    } catch (e) {
      print('Error checking seat: $e');
      return false;
    }
  }

  Future<void> cleanupOldShowtimes() async {
    try {
      final now = DateTime.now();
      final cutoffDate = now.subtract(const Duration(days: 1));

      print('Cleanup old showtimes before ${cutoffDate}');
    } catch (e) {
      print('Error cleaning up: $e');
    }
  }
}