// Cinema Model
class Cinema {
  final String id;
  final String name;
  final String address;
  final String distance;
  final List<String> facilities;

  Cinema({
    required this.id,
    required this.name,
    required this.address,
    required this.distance,
    required this.facilities,
  });
}

// Showtime Model
class Showtime {
  final String id;
  final String time;
  final String type; // 2D, 3D, IMAX
  final double price;
  final bool available;

  Showtime({
    required this.id,
    required this.time,
    required this.type,
    this.price = 10.0,
    this.available = true,
  });
}

// Seat Model
enum SeatStatus { available, selected, occupied }

class Seat {
  final String id;
  final int row;
  final int number;
  SeatStatus status;
  final String type; // regular, vip

  Seat({
    required this.id,
    required this.row,
    required this.number,
    this.status = SeatStatus.available,
    this.type = 'regular',
  });

  double get price {
    return type == 'vip' ? 15.0 : 10.0;
  }

  // Convert to string format for storage
  String toSeatString() {
    return '${String.fromCharCode(65 + row)}$number';
  }

  // Create from string format
  static Seat fromSeatString(String seatStr, {String type = 'regular'}) {
    final row = seatStr.codeUnitAt(0) - 65; // A=0, B=1, etc
    final number = int.parse(seatStr.substring(1));
    return Seat(
      id: 'seat_${row}_$number',
      row: row,
      number: number,
      type: type,
    );
  }
}

// Booking Model - UNIFIED VERSION
class Booking {
  final String? id; // Null khi tạo mới, có giá trị sau khi save
  final int movieId;
  final String movieTitle;
  final String posterUrl;
  final String cinema;
  final String date; // Format: "dd/MM/yyyy"
  final String time; // Format: "HH:mm"
  final List<String> seats; // Lưu dạng string: ["A1", "A2"]
  final double totalPrice;
  final String status; // confirmed, cancelled
  final DateTime bookingDate;
  final String qrCode;

  Booking({
    this.id,
    required this.movieId,
    required this.movieTitle,
    required this.posterUrl,
    required this.cinema,
    required this.date,
    required this.time,
    required this.seats,
    required this.totalPrice,
    this.status = 'confirmed',
    required this.bookingDate,
    required this.qrCode,
  });

  // Constructor từ Seat objects
  factory Booking.fromSeats({
    String? id,
    required int movieId,
    required String movieTitle,
    required String posterUrl,
    required String cinema,
    required String date,
    required String time,
    required List<Seat> seatObjects,
    DateTime? bookingDate,
    String? qrCode,
  }) {
    final totalPrice = seatObjects.fold(0.0, (sum, seat) => sum + seat.price);
    final seatStrings = seatObjects.map((s) => s.toSeatString()).toList();
    final now = DateTime.now();
    
    return Booking(
      id: id,
      movieId: movieId,
      movieTitle: movieTitle,
      posterUrl: posterUrl,
      cinema: cinema,
      date: date,
      time: time,
      seats: seatStrings,
      totalPrice: totalPrice,
      bookingDate: bookingDate ?? now,
      qrCode: qrCode ?? 'BOOKING-${now.millisecondsSinceEpoch}',
    );
  }

  // Convert to Map for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'movieId': movieId,
      'movieTitle': movieTitle,
      'posterUrl': posterUrl,
      'cinema': cinema,
      'date': date,
      'time': time,
      'seats': seats,
      'totalPrice': totalPrice,
      'status': status,
      'bookingDate': bookingDate.toIso8601String(),
      'qrCode': qrCode,
    };
  }

  // Create from Map
  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] as String?,
      movieId: json['movieId'] as int,
      movieTitle: json['movieTitle'] as String,
      posterUrl: json['posterUrl'] as String,
      cinema: json['cinema'] as String,
      date: json['date'] as String,
      time: json['time'] as String,
      seats: List<String>.from(json['seats']),
      totalPrice: (json['totalPrice'] as num).toDouble(),
      status: json['status'] as String? ?? 'confirmed',
      bookingDate: DateTime.parse(json['bookingDate'] as String),
      qrCode: json['qrCode'] as String,
    );
  }

  // Copy with method
  Booking copyWith({
    String? id,
    int? movieId,
    String? movieTitle,
    String? posterUrl,
    String? cinema,
    String? date,
    String? time,
    List<String>? seats,
    double? totalPrice,
    String? status,
    DateTime? bookingDate,
    String? qrCode,
  }) {
    return Booking(
      id: id ?? this.id,
      movieId: movieId ?? this.movieId,
      movieTitle: movieTitle ?? this.movieTitle,
      posterUrl: posterUrl ?? this.posterUrl,
      cinema: cinema ?? this.cinema,
      date: date ?? this.date,
      time: time ?? this.time,
      seats: seats ?? this.seats,
      totalPrice: totalPrice ?? this.totalPrice,
      status: status ?? this.status,
      bookingDate: bookingDate ?? this.bookingDate,
      qrCode: qrCode ?? this.qrCode,
    );
  }
}