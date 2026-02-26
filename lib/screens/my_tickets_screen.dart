import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../constants/app_constants.dart';
import '../models/booking_models.dart';
import '../services/booking_storage_service.dart';

class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> with SingleTickerProviderStateMixin {
  final BookingStorageService _bookingService = BookingStorageService();
  late TabController _tabController;
  List<Booking> _upcomingBookings = [];
  List<Booking> _pastBookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadBookings() async {
    setState(() => _isLoading = true);
    
    try {
      final upcoming = await _bookingService.getUpcomingBookings();
      final past = await _bookingService.getPastBookings();
      
      setState(() {
        _upcomingBookings = upcoming;
        _pastBookings = past;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải vé: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(AppConstants.primaryColor),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Vé của tôi',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Color(AppConstants.accentColor),
          labelColor: Color(AppConstants.accentColor),
          unselectedLabelColor: Color(AppConstants.greyColor),
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.poppins(),
          tabs: const [
            Tab(text: 'Sắp chiếu'),
            Tab(text: 'Lịch sử'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(AppConstants.accentColor),
              ),
            )
          : RefreshIndicator(
              color: Color(AppConstants.accentColor),
              onRefresh: _loadBookings,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildBookingsList(_upcomingBookings, isUpcoming: true),
                  _buildBookingsList(_pastBookings, isUpcoming: false),
                ],
              ),
            ),
    );
  }

  Widget _buildBookingsList(List<Booking> bookings, {required bool isUpcoming}) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              size: 80,
              color: Color(AppConstants.greyColor),
            ),
            const SizedBox(height: 16),
            Text(
              isUpcoming ? 'Chưa có vé nào' : 'Chưa có lịch sử',
              style: GoogleFonts.poppins(
                fontSize: 18,
                color: Color(AppConstants.greyColor),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        return _buildTicketCard(bookings[index], isUpcoming: isUpcoming);
      },
    );
  }

  Widget _buildTicketCard(Booking booking, {required bool isUpcoming}) {
    return GestureDetector(
      onTap: () => _showTicketDetail(booking),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Color(AppConstants.secondaryColor),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            // Movie Info
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Poster
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: booking.posterUrl,
                      width: 70,
                      height: 100,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Color(AppConstants.primaryColor),
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Color(AppConstants.primaryColor),
                        child: const Icon(Icons.movie, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.movieTitle,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        _buildInfoRow(Icons.business, booking.cinema),
                        const SizedBox(height: 4),
                        _buildInfoRow(Icons.calendar_today, booking.date),
                        const SizedBox(height: 4),
                        _buildInfoRow(Icons.access_time, booking.time),
                        const SizedBox(height: 4),
                        _buildInfoRow(Icons.event_seat, booking.seats.join(', ')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Divider
            Container(
              height: 1,
              color: Color(AppConstants.primaryColor),
            ),
            // Footer
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tổng tiền',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Color(AppConstants.greyColor),
                        ),
                      ),
                      Text(
                        '\$${booking.totalPrice.toStringAsFixed(2)}',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(AppConstants.accentColor),
                        ),
                      ),
                    ],
                  ),
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: booking.status == 'confirmed'
                          ? Colors.green.withOpacity(0.2)
                          : Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      booking.status == 'confirmed' ? 'Đã xác nhận' : 'Đã hủy',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: booking.status == 'confirmed' ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Color(AppConstants.greyColor)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Color(AppConstants.greyColor),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _showTicketDetail(Booking booking) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          color: Color(AppConstants.secondaryColor),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Color(AppConstants.greyColor),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // QR Code
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: QrImageView(
                        data: booking.qrCode,
                        version: QrVersions.auto,
                        size: 200.0,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Mã đặt vé: ${booking.id}',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Color(AppConstants.greyColor),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Movie info
                    _buildDetailRow('Phim', booking.movieTitle),
                    _buildDetailRow('Rạp', booking.cinema),
                    _buildDetailRow('Ngày', booking.date),
                    _buildDetailRow('Giờ', booking.time),
                    _buildDetailRow('Ghế', booking.seats.join(', ')),
                    _buildDetailRow('Tổng tiền', '\$${booking.totalPrice.toStringAsFixed(2)}'),
                    const SizedBox(height: 24),
                    // Cancel button (chỉ hiện với vé upcoming)
                    if (booking.status == 'confirmed')
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => _confirmCancelBooking(booking),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Hủy vé',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start, 
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Color(AppConstants.greyColor),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmCancelBooking(Booking booking) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(AppConstants.secondaryColor),
        title: Text(
          'Hủy vé',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        content: Text(
          'Bạn có chắc chắn muốn hủy vé này?',
          style: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Không',
              style: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
            ),
          ),
          TextButton(
            onPressed: () async {
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);

              navigator.pop();

              navigator.pop();
              
              // Hủy booking
              final success = await _bookingService.cancelBooking(booking.id!);

              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(content: Text('Đã hủy vé thành công')),
                );
                _loadBookings(); // Reload
              } else {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(content: Text('Hủy vé thất bại')),
                );
              }
            },
            child: Text(
              'Hủy vé',
              style: GoogleFonts.poppins(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}