import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/booking_models.dart';
import 'seat_sync_service.dart';

class BookingStorageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth auth = FirebaseAuth.instance;
  final SeatSyncService _seatSyncService = SeatSyncService();

  String? get _userId => auth.currentUser?.uid;

  CollectionReference get _userBookingsRef {
    if (_userId == null) throw Exception('User not logged in');
    return _firestore.collection('users').doc(_userId).collection('bookings');
  }

  // Save booking VÀ đánh dấu ghế
  Future<bool> saveBooking(Booking booking) async {
    try {
      if (_userId == null) {
        print('User not logged in');
        return false;
      }

      // 1. Save booking
      final docRef = await _userBookingsRef.add(booking.toJson());
      await docRef.update({'id': docRef.id});
      
      // 2. Đánh dấu ghế là đã đặt
      final seatMarked = await _seatSyncService.markSeatsAsOccupied(
        cinema: booking.cinema,
        date: booking.date,
        time: booking.time,
        seatIds: booking.seats,
        bookingId: docRef.id,
      );

      if (!seatMarked) {
        print('Warning: Seats not marked as occupied');
      }
      
      print('Booking saved successfully with ID: ${docRef.id}');
      return true;
    } catch (e) {
      print('Save booking error: $e');
      return false;
    }
  }

  Future<List<Booking>> getAllBookings() async {
    try {
      if (_userId == null) return [];

      final snapshot = await _userBookingsRef
          .orderBy('bookingDate', descending: true)
          .get();

      print('Loaded ${snapshot.docs.length} total bookings');
      
      return snapshot.docs
          .map((doc) => Booking.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Get bookings error: $e');
      return [];
    }
  }

  Future<List<Booking>> getUpcomingBookings() async {
    try {
      if (_userId == null) return [];

      final now = DateTime.now();
      
      final snapshot = await _userBookingsRef
          .where('status', isEqualTo: 'confirmed')
          .get();

      final bookings = snapshot.docs
          .map((doc) => Booking.fromJson(doc.data() as Map<String, dynamic>))
          .where((booking) {
            try {
              final dateParts = booking.date.split('/');
              final day = int.parse(dateParts[0]);
              final month = int.parse(dateParts[1]);
              final year = int.parse(dateParts[2]);
              
              final timeParts = booking.time.split(':');
              final hour = int.parse(timeParts[0]);
              final minute = int.parse(timeParts[1]);
              
              final showtimeDateTime = DateTime(year, month, day, hour, minute);
              final isUpcoming = showtimeDateTime.isAfter(now);
              
              print(' ${booking.movieTitle}');
              print('   Showtime: $showtimeDateTime');
              print('   Now: $now');
              print('   Is Upcoming: $isUpcoming');
              
              return isUpcoming;
            } catch (e) {
              print('Parse error: $e');
              return true;
            }
          })
          .toList();

      bookings.sort((a, b) => a.bookingDate.compareTo(b.bookingDate));

      print('Loaded ${bookings.length} upcoming bookings');
      return bookings;
    } catch (e) {
      print('Get upcoming bookings error: $e');
      return [];
    }
  }

  Future<List<Booking>> getPastBookings() async {
    try {
      if (_userId == null) return [];

      final now = DateTime.now();
      
      final snapshot = await _userBookingsRef.get();

      final bookings = snapshot.docs
          .map((doc) => Booking.fromJson(doc.data() as Map<String, dynamic>))
          .where((booking) {
            if (booking.status == 'cancelled') return true;
            
            try {
              final dateParts = booking.date.split('/');
              final day = int.parse(dateParts[0]);
              final month = int.parse(dateParts[1]);
              final year = int.parse(dateParts[2]);
              
              final timeParts = booking.time.split(':');
              final hour = int.parse(timeParts[0]);
              final minute = int.parse(timeParts[1]);
              
              final showtimeDateTime = DateTime(year, month, day, hour, minute);
              
              return showtimeDateTime.isBefore(now) || showtimeDateTime.isAtSameMomentAs(now);
            } catch (e) {
              print('Parse error: $e');
              return false;
            }
          })
          .toList();

      bookings.sort((a, b) => b.bookingDate.compareTo(a.bookingDate));

      print('Loaded ${bookings.length} past bookings');
      return bookings;
    } catch (e) {
      print('Get past bookings error: $e');
      return [];
    }
  }

  Future<int> getBookingsCount() async {
    try {
      if (_userId == null) return 0;
      final snapshot = await _userBookingsRef.get();
      return snapshot.docs.length;
    } catch (e) {
      print('Get bookings count error: $e');
      return 0;
    }
  }

  Future<Booking?> getBookingById(String bookingId) async {
    try {
      if (_userId == null) return null;
      final doc = await _userBookingsRef.doc(bookingId).get();
      if (!doc.exists) return null;
      return Booking.fromJson(doc.data() as Map<String, dynamic>);
    } catch (e) {
      print('Get booking by ID error: $e');
      return null;
    }
  }

  // Cancel booking VÀ giải phóng ghế
  Future<bool> cancelBooking(String bookingId) async {
    try {
      if (_userId == null) return false;

      // 1. Lấy thông tin booking trước khi cancel
      final booking = await getBookingById(bookingId);
      if (booking == null) {
        print('❌ Booking not found');
        return false;
      }

      // 2. Update status
      await _userBookingsRef.doc(bookingId).update({
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 3. Giải phóng ghế
      final seatsReleased = await _seatSyncService.releaseSeats(
        cinema: booking.cinema,
        date: booking.date,
        time: booking.time,
        seatIds: booking.seats,
      );

      if (!seatsReleased) {
        print('Warning: Seats not released');
      }

      print('Booking cancelled: $bookingId');
      return true;
    } catch (e) {
      print('Cancel booking error: $e');
      return false;
    }
  }

  Future<bool> deleteBooking(String bookingId) async {
    try {
      if (_userId == null) return false;

      // Lấy booking info để giải phóng ghế
      final booking = await getBookingById(bookingId);
      
      await _userBookingsRef.doc(bookingId).delete();

      // Giải phóng ghế nếu booking tồn tại
      if (booking != null && booking.status == 'confirmed') {
        await _seatSyncService.releaseSeats(
          cinema: booking.cinema,
          date: booking.date,
          time: booking.time,
          seatIds: booking.seats,
        );
      }

      print('Booking deleted: $bookingId');
      return true;
    } catch (e) {
      print('Delete booking error: $e');
      return false;
    }
  }

  Future<List<Booking>> getBookingsByStatus(String status) async {
    try {
      if (_userId == null) return [];
      final snapshot = await _userBookingsRef
          .where('status', isEqualTo: status)
          .orderBy('bookingDate', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => Booking.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Get bookings by status error: $e');
      return [];
    }
  }

  Stream<List<Booking>> bookingsStream() {
    if (_userId == null) return Stream.value([]);
    return _userBookingsRef
        .orderBy('bookingDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Booking.fromJson(doc.data() as Map<String, dynamic>))
            .toList());
  }

  Future<bool> deleteAllBookings() async {
    try {
      if (_userId == null) return false;
      final snapshot = await _userBookingsRef.get();
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
      print('All bookings deleted');
      return true;
    } catch (e) {
      print('Delete all bookings error: $e');
      return false;
    }
  }
}