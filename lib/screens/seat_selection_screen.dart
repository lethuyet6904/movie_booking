import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/movie.dart';
import '../models/booking_models.dart';
import '../constants/app_constants.dart';
import '../services/seat_sync_service.dart';
import 'payment_screen.dart';

class SeatSelectionScreen extends StatefulWidget {
  final Movie movie;
  final Cinema cinema;
  final Showtime showtime;
  final DateTime selectedDate;

  const SeatSelectionScreen({
    super.key,
    required this.movie,
    required this.cinema,
    required this.showtime,
    required this.selectedDate,
  });

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  final SeatSyncService _seatSyncService = SeatSyncService();
  final List<List<Seat>> _seats = [];
  final int _rows = 9;
  final int _seatsPerRow = 10;
  
  bool _isLoadingSeats = true;

  @override
  void initState() {
    super.initState();
    _initializeSeats();
    _loadOccupiedSeats();
    _listenToSeatChanges();
  }

  void _initializeSeats() {
    for (int row = 0; row < _rows; row++) {
      List<Seat> rowSeats = [];
      for (int seat = 1; seat <= _seatsPerRow; seat++) {
        final isVip = row >= 5 && row <= 6;
        
        rowSeats.add(Seat(
          id: '${String.fromCharCode(65 + row)}$seat',
          row: row,
          number: seat,
          status: SeatStatus.available,
          type: isVip ? 'vip' : 'regular',
        ));
      }
      _seats.add(rowSeats);
    }
  }

  // Load ghế đã đặt từ Firestore
  Future<void> _loadOccupiedSeats() async {
    setState(() => _isLoadingSeats = true);

    try {
      final dateStr = _formatDate(widget.selectedDate);
      final occupiedSeatIds = await _seatSyncService.getOccupiedSeats(
        cinema: widget.cinema.name,
        date: dateStr,
        time: widget.showtime.time,
      );

      setState(() {
        _updateSeatsStatus(occupiedSeatIds);
        _isLoadingSeats = false;
      });

      print('Loaded ${occupiedSeatIds.length} occupied seats');
    } catch (e) {
      print('Error loading occupied seats: $e');
      setState(() => _isLoadingSeats = false);
    }
  }

  // Listen real-time changes
  void _listenToSeatChanges() {
    final dateStr = _formatDate(widget.selectedDate);
    
    _seatSyncService.watchOccupiedSeats(
      cinema: widget.cinema.name,
      date: dateStr,
      time: widget.showtime.time,
    ).listen((occupiedSeatIds) {
      if (mounted) {
        setState(() {
          _updateSeatsStatus(occupiedSeatIds);
        });
        print('Real-time update: ${occupiedSeatIds.length} seats occupied');
      }
    });
  }

  // Cập nhật trạng thái ghế
  void _updateSeatsStatus(List<String> occupiedSeatIds) {
    for (var row in _seats) {
      for (var seat in row) {
        // Nếu ghế đang được chọn bởi user hiện tại, giữ nguyên
        if (seat.status == SeatStatus.selected) continue;
        
        // Nếu ghế có trong danh sách occupied
        if (occupiedSeatIds.contains(seat.id)) {
          seat.status = SeatStatus.occupied;
        } else {
          seat.status = SeatStatus.available;
        }
      }
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  List<Seat> get _selectedSeats {
    return _seats
        .expand((row) => row)
        .where((seat) => seat.status == SeatStatus.selected)
        .toList();
  }

  double get _totalPrice {
    return _selectedSeats.fold(0.0, (sum, seat) => sum + seat.price);
  }

  void _toggleSeat(Seat seat) {
    if (seat.status == SeatStatus.occupied) {
      // Hiển thị thông báo ghế đã được đặt
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ghế ${seat.id} đã có người đặt'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      if (seat.status == SeatStatus.available) {
        seat.status = SeatStatus.selected;
      } else {
        seat.status = SeatStatus.available;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(AppConstants.primaryColor),
      appBar: AppBar(
        backgroundColor: Color(AppConstants.primaryColor),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Chọn ghế',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: _isLoadingSeats
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(AppConstants.accentColor),
              ),
            )
          : Column(
              children: [
                // Booking Info
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(AppConstants.secondaryColor),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.movie.title,
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${widget.cinema.name} • ${widget.showtime.time}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Color(AppConstants.greyColor),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Color(AppConstants.accentColor),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              widget.showtime.type,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Screen
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      CustomPaint(
                        size: const Size(300, 20),
                        painter: ScreenPainter(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'MÀN HÌNH',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Color(AppConstants.greyColor),
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),

                // Seats Grid
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        for (int row = 0; row < _rows; row++) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 30,
                                child: Text(
                                  String.fromCharCode(65 + row),
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Color(AppConstants.greyColor),
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              for (int seat = 0; seat < _seatsPerRow; seat++) ...[
                                _buildSeat(_seats[row][seat]),
                                if (seat == 4) const SizedBox(width: 16),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ),

                // Legend
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(AppConstants.secondaryColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildLegend(Colors.white, 'Trống'),
                      _buildLegend(Color(AppConstants.accentColor), 'Đã chọn'),
                      _buildLegend(Colors.grey, 'Đã đặt'),
                      _buildLegend(Colors.purple, 'VIP'),
                    ],
                  ),
                ),

                // Bottom Bar
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Color(AppConstants.secondaryColor),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _selectedSeats.isEmpty
                                    ? 'Chưa chọn ghế'
                                    : 'Ghế: ${_selectedSeats.map((s) => s.id).join(", ")}',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Color(AppConstants.greyColor),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '\$${_totalPrice.toStringAsFixed(2)}',
                                style: GoogleFonts.poppins(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(AppConstants.accentColor),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: _selectedSeats.isEmpty
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PaymentScreen(
                                        movie: widget.movie,
                                        cinema: widget.cinema,
                                        showtime: widget.showtime,
                                        selectedDate: widget.selectedDate,
                                        selectedSeats: _selectedSeats,
                                      ),
                                    ),
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(AppConstants.accentColor),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            disabledBackgroundColor: Colors.grey,
                          ),
                          child: Text(
                            'Tiếp tục',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSeat(Seat seat) {
    Color seatColor;
    switch (seat.status) {
      case SeatStatus.available:
        seatColor = seat.type == 'vip' ? Colors.purple : Colors.white;
        break;
      case SeatStatus.selected:
        seatColor = Color(AppConstants.accentColor);
        break;
      case SeatStatus.occupied:
        seatColor = Colors.grey;
        break;
    }

    return GestureDetector(
      onTap: () => _toggleSeat(seat),
      child: Container(
        width: 24,
        height: 24,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: seat.status == SeatStatus.occupied
              ? seatColor
              : Colors.transparent,
          border: Border.all(
            color: seatColor,
            width: 2,
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(8),
            topRight: Radius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: label == "Đã chọn" || label == 'Trống' || label == 'VIP'
                ? Colors.transparent
                : color,
            border: Border.all(color: color, width: 2),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: Color(AppConstants.greyColor),
          ),
        ),
      ],
    );
  }
}

class ScreenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final path = Path();
    path.moveTo(0, size.height);
    path.quadraticBezierTo(
      size.width / 2,
      0,
      size.width,
      size.height,
    );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}