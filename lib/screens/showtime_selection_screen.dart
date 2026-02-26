import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/movie.dart';
import '../models/booking_models.dart';
import '../constants/app_constants.dart';
import 'seat_selection_screen.dart';

class ShowtimeSelectionScreen extends StatefulWidget {
  final Movie movie;
  final Cinema cinema;

  const ShowtimeSelectionScreen({
    super.key,
    required this.movie,
    required this.cinema,
  });

  @override
  State<ShowtimeSelectionScreen> createState() =>
      _ShowtimeSelectionScreenState();
}

class _ShowtimeSelectionScreenState extends State<ShowtimeSelectionScreen> {
  DateTime _selectedDate = DateTime.now();
  final List<DateTime> _dates = List.generate(
    7,
    (index) => DateTime.now().add(Duration(days: index)),
  );

  final Map<String, List<Showtime>> _showtimes = {
    '2D': [
      Showtime(id: '1', time: '09:00', type: '2D', price: 8.0),
      Showtime(id: '2', time: '11:30', type: '2D', price: 8.0),
      Showtime(id: '3', time: '14:00', type: '2D', price: 10.0),
      Showtime(id: '4', time: '16:30', type: '2D', price: 10.0),
      Showtime(id: '5', time: '19:00', type: '2D', price: 12.0),
      Showtime(id: '6', time: '21:30', type: '2D', price: 12.0),
    ],
    '3D': [
      Showtime(id: '7', time: '10:00', type: '3D', price: 12.0),
      Showtime(id: '8', time: '13:00', type: '3D', price: 14.0),
      Showtime(id: '9', time: '16:00', type: '3D', price: 14.0),
      Showtime(id: '10', time: '19:30', type: '3D', price: 16.0),
      Showtime(id: '11', time: '22:00', type: '3D', price: 16.0),
    ],
    'IMAX': [
      Showtime(id: '12', time: '12:00', type: 'IMAX', price: 18.0),
      Showtime(id: '13', time: '15:30', type: 'IMAX', price: 20.0),
      Showtime(id: '14', time: '18:30', type: 'IMAX', price: 20.0),
      Showtime(id: '15', time: '21:00', type: 'IMAX', price: 22.0),
    ],
  };

  // CHECK: Suất chiếu đã qua chưa?
  bool _isShowtimePast(Showtime showtime) {
    final now = DateTime.now();

    if (_selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day) {

      final timeParts = showtime.time.split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      final showtimeDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );

      return showtimeDateTime.isBefore(now);
    }

    return false;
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
          'Chọn suất chiếu',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cinema Info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(AppConstants.secondaryColor),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.location_on,
                  color: Color(AppConstants.accentColor),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.cinema.name,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        widget.cinema.address,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Color(AppConstants.greyColor),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Date Selection
          Container(
            height: 100,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _dates.length,
              itemBuilder: (context, index) {
                return _buildDateCard(_dates[index]);
              },
            ),
          ),

          // Showtimes by Type
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildShowtimeSection('2D'),
                const SizedBox(height: 24),
                _buildShowtimeSection('3D'),
                const SizedBox(height: 24),
                _buildShowtimeSection('IMAX'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateCard(DateTime date) {
    final isSelected = _selectedDate.year == date.year &&
        _selectedDate.month == date.month &&
        _selectedDate.day == date.day;
    final dayName = _getDayName(date.weekday);
    final day = date.day.toString();

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedDate = date;
        });
      },
      child: Container(
        width: 70,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Color(AppConstants.accentColor)
              : Color(AppConstants.secondaryColor),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Color(AppConstants.accentColor)
                : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              dayName,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: isSelected ? Colors.white : Color(AppConstants.greyColor),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              day,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShowtimeSection(String type) {
    final showtimes = _showtimes[type] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          type,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: showtimes.map((showtime) {
            return _buildShowtimeChip(showtime);
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildShowtimeChip(Showtime showtime) {
    final isPast = _isShowtimePast(showtime);
    
    return GestureDetector(
      onTap: isPast
          ? () {
              // Suất đã qua -> Hiện thông báo
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Suất chiếu ${showtime.time} đã qua. Vui lòng chọn suất khác.'),
                  backgroundColor: Colors.orange,
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          : () {
              // Suất còn hiệu lực -> Cho phép đặt vé
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SeatSelectionScreen(
                    movie: widget.movie,
                    cinema: widget.cinema,
                    showtime: showtime,
                    selectedDate: _selectedDate,
                  ),
                ),
              );
            },
      child: Opacity(
        opacity: isPast ? 0.4 : 1.0, // Mờ đi nếu đã qua
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: isPast 
                ? Colors.grey.shade800 
                : Color(AppConstants.secondaryColor),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPast
                  ? Colors.grey.shade700
                  : Color(AppConstants.accentColor).withOpacity(0.3),
            ),
          ),
          child: Column(
            children: [
              Text(
                showtime.time,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isPast ? Colors.grey : Colors.white,
                  decoration: isPast ? TextDecoration.lineThrough : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '\$${showtime.price.toStringAsFixed(2)}',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: isPast 
                      ? Colors.grey 
                      : Color(AppConstants.accentColor),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'T2';
      case 2:
        return 'T3';
      case 3:
        return 'T4';
      case 4:
        return 'T5';
      case 5:
        return 'T6';
      case 6:
        return 'T7';
      case 7:
        return 'CN';
      default:
        return '';
    }
  }
}