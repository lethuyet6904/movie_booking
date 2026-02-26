import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_constants.dart';
import '../services/auth_service.dart';
import '../services/booking_storage_service.dart';
import '../services/favorite_service.dart';
import '../models/booking_models.dart';
import 'login_screen.dart';
import 'favorites_screen.dart';
import 'my_tickets_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final BookingStorageService _bookingService = BookingStorageService();
  final FavoriteService _favoriteService = FavoriteService();
  
  Map<String, dynamic>? _userData;
  int _totalBookings = 0;
  int _totalFavorites = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    
    try {
      final userData = await _authService.getUserData();
      final bookingsCount = await _bookingService.getBookingsCount();
      final favoritesCount = await _favoriteService.getFavoritesCount();
      
      setState(() {
        _userData = userData;
        _totalBookings = bookingsCount;
        _totalFavorites = favoritesCount;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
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
          'Tài khoản',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        leading: Navigator.canPop(context) 
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(AppConstants.accentColor),
              ),
            )
          : RefreshIndicator(
              color: Color(AppConstants.accentColor),
              onRefresh: _loadUserData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProfileHeader(),
                    const SizedBox(height: 32),
                    _buildStatsCard(),
                    const SizedBox(height: 24),
                    
                    //PHẦN VÉ
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Vé của bạn",
                          style: GoogleFonts.poppins(
                            fontSize: 18, 
                            fontWeight: FontWeight.bold,
                            color: Colors.white
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const MyTicketsScreen()),
                            );
                          },
                          child: Text(
                            'Xem tất cả',
                            style: GoogleFonts.poppins(
                              color: Color(AppConstants.accentColor),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildBookingHistoryList(),
                    
                    const SizedBox(height: 24),
                    _buildInfoSection(),
                    const SizedBox(height: 24),
                    _buildActionsSection(),
                    const SizedBox(height: 24),
                    _buildLogoutButton(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBookingHistoryList() {
    return FutureBuilder<List<Booking>>(
      future: _bookingService.getAllBookings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Text('Lỗi tải vé: ${snapshot.error}', style: TextStyle(color: Colors.red));
        }
        final bookings = snapshot.data ?? [];

        if (bookings.isEmpty) {
          return Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(AppConstants.secondaryColor),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text("Bạn chưa có vé nào", style: TextStyle(color: Colors.grey)),
            ),
          );
        }

        final displayBookings = bookings.take(3).toList();

        return Column(
          children: displayBookings.map((booking) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color(AppConstants.secondaryColor),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    booking.posterUrl,
                    width: 50,
                    height: 75,
                    fit: BoxFit.cover,
                    errorBuilder: (c, o, s) => Container(width: 50, height: 75, color: Colors.grey),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.movieTitle,
                        style: GoogleFonts.poppins(
                          color: Colors.white, 
                          fontWeight: FontWeight.bold,
                          fontSize: 16
                        ),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${booking.date} - ${booking.time}',
                        style: GoogleFonts.poppins(color: Color(AppConstants.accentColor), fontSize: 13),
                      ),
                      Text(
                        booking.cinema,
                        style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                )
              ],
            ),
          )).toList(),
        );
      },
    );
  }

  Widget _buildProfileHeader() {
    final name = _userData?['name'] ?? 'User';
    final email = _userData?['email'] ?? '';
    
    return Column(
      children: [
        //AVATAR CÓ NÚT EDIT
        Stack(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(AppConstants.accentColor),
              ),
              child: Center(
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                  style: GoogleFonts.poppins(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Chức năng đổi ảnh đang phát triển'),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Color(AppConstants.accentColor),
                    shape: BoxShape.circle,
                    border: Border.all(color: Color(AppConstants.primaryColor), width: 2),
                  ),
                  child: const Icon(
                    Icons.edit,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          name,
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          email,
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: Color(AppConstants.greyColor),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(Icons.confirmation_number, 'Vé đã đặt', _totalBookings.toString()),
          Container(width: 1, height: 40, color: Color(AppConstants.primaryColor)),
          _buildStatItem(Icons.favorite, 'Yêu thích', _totalFavorites.toString(), onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FavoritesScreen()),
            ).then((_) => _loadUserData());
          }),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: Color(AppConstants.accentColor), size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Color(AppConstants.greyColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildInfoTile(
            Icons.person_outline,
            'Họ và tên',
            _userData?['name'] ?? 'Chưa cập nhật',
            onTap: () => _showEditDialog('name', 'Họ và tên', _userData?['name'] ?? ''),
          ),
          _buildDivider(),
          _buildInfoTile(
            Icons.email_outlined,
            'Email',
            _userData?['email'] ?? 'Chưa cập nhật',
          ),
          _buildDivider(),
          _buildInfoTile(
            Icons.phone_outlined,
            'Số điện thoại',
            _userData?['phone'] ?? 'Chưa cập nhật',
            onTap: () => _showEditDialog('phone', 'Số điện thoại', _userData?['phone'] ?? ''),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value, {VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: Color(AppConstants.accentColor)),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 14,
          color: Color(AppConstants.greyColor),
        ),
      ),
      subtitle: Text(
        value,
        style: GoogleFonts.poppins(
          fontSize: 16,
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: onTap != null
          ? Icon(Icons.edit_outlined, color: Color(AppConstants.greyColor), size: 20)
          : null,
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return Divider(
      color: Color(AppConstants.primaryColor),
      height: 1,
      indent: 16,
      endIndent: 16,
    );
  }

  Widget _buildActionsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // THÊM NÚT FAVORITES
          _buildActionTile(
            Icons.favorite_outline,
            'Phim yêu thích',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoritesScreen()),
              ).then((_) => _loadUserData());
            },
          ),
          _buildDivider(),
          _buildActionTile(
            Icons.lock_outline,
            'Đổi mật khẩu',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Chức năng đang phát triển')),
              );
            },
          ),
          _buildDivider(),
          _buildActionTile(
            Icons.help_outline,
            'Trợ giúp',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Chức năng đang phát triển')),
              );
            },
          ),
          _buildDivider(),
          _buildActionTile(
            Icons.info_outline,
            'Về chúng tôi',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('CINEMAX - Ứng dụng đặt vé xem phim')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String title, {VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: Color(AppConstants.accentColor)),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
          color: Colors.white,
        ),
      ),
      trailing: Icon(Icons.chevron_right, color: Color(AppConstants.greyColor)),
      onTap: onTap,
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _handleLogout,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red,
          side: const BorderSide(color: Colors.red),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.logout),
        label: Text(
          'Đăng xuất',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  void _showEditDialog(String field, String title, String currentValue) {
    final controller = TextEditingController(text: currentValue);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(AppConstants.secondaryColor),
        title: Text(
          'Chỉnh sửa $title',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          style: GoogleFonts.poppins(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Nhập $title mới',
            hintStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
            filled: true,
            fillColor: Color(AppConstants.primaryColor),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Hủy',
              style: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
            ),
          ),
          TextButton(
            onPressed: () async {
              final newValue = controller.text.trim();
              if (newValue.isNotEmpty) {
                final success = await _authService.updateUserData({field: newValue});
                
                if (success) {
                  Navigator.pop(context);
                  _loadUserData();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cập nhật thành công')),
                    );
                  }
                }
              }
            },
            child: Text(
              'Lưu',
              style: GoogleFonts.poppins(color: Color(AppConstants.accentColor)),
            ),
          ),
        ],
      ),
    );
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Color(AppConstants.secondaryColor),
        title: Text(
          'Đăng xuất',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        content: Text(
          'Bạn có chắc chắn muốn đăng xuất?',
          style: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Hủy',
              style: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
            ),
          ),
          TextButton(
            onPressed: () async {
              // 1. Đóng dialog
              Navigator.of(dialogContext).pop();
              
              // 2. Hiển thị loading
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => Center(
                  child: CircularProgressIndicator(
                    color: Color(AppConstants.accentColor),
                  ),
                ),
              );
              
              // 3. Đăng xuất
              await _authService.logout();
              
              // 4. Đợi 1 chút cho Firebase xử lý
              await Future.delayed(const Duration(milliseconds: 500));
              
              // 5. Navigate về login (xóa tất cả routes)
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: Text(
              'Đăng xuất',
              style: GoogleFonts.poppins(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}