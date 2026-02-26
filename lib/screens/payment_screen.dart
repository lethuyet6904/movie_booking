import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/movie.dart';
import '../models/booking_models.dart';
import '../constants/app_constants.dart';
import 'booking_confirmation_screen.dart';

class PaymentScreen extends StatefulWidget {
  final Movie movie;
  final Cinema cinema;
  final Showtime showtime;
  final DateTime selectedDate;
  final List<Seat> selectedSeats;

  const PaymentScreen({
    super.key,
    required this.movie,
    required this.cinema,
    required this.showtime,
    required this.selectedDate,
    required this.selectedSeats,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _selectedPaymentMethod = 'credit_card';
  bool _isProcessing = false;
  
  // Form controllers
  final _cardNumberController = TextEditingController();
  final _cardHolderController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  
  final _formKey = GlobalKey<FormState>();

  final List<Map<String, dynamic>> _paymentMethods = [
    {
      'id': 'credit_card',
      'name': 'Thẻ tín dụng',
      'icon': Icons.credit_card,
      'subtitle': 'Visa, Mastercard, JCB',
    },
    {
      'id': 'momo',
      'name': 'Ví MoMo',
      'icon': Icons.account_balance_wallet,
      'subtitle': 'Thanh toán qua MoMo',
    },
    {
      'id': 'zalopay',
      'name': 'ZaloPay',
      'icon': Icons.payment,
      'subtitle': 'Thanh toán qua ZaloPay',
    },
  ];

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cardHolderController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  double get _subtotal {
    return widget.selectedSeats.fold(0.0, (sum, seat) => sum + seat.price);
  }

  double get _serviceFee => _subtotal * 0.05;
  double get _total => _subtotal + _serviceFee;

  String get _seatsString {
    return widget.selectedSeats
        .map((s) => '${String.fromCharCode(65 + s.row)}${s.number}')
        .join(', ');
  }

  String get _formattedDate {
    return DateFormat('dd/MM/yyyy').format(widget.selectedDate);
  }

  Future<void> _processPayment() async {
    if (_selectedPaymentMethod == 'credit_card') {
      if (!_formKey.currentState!.validate()) {
        return;
      }
    }

    setState(() => _isProcessing = true);

    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    final isSuccess = true;
    
    if (isSuccess) {
      final now = DateTime.now();
      final booking = Booking(
        movieId: widget.movie.id,
        movieTitle: widget.movie.title,
        posterUrl: widget.movie.posterUrl,
        cinema: widget.cinema.name,
        date: _formattedDate, // "06/01/2026"
        time: widget.showtime.time,
        seats: widget.selectedSeats
            .map((s) => '${String.fromCharCode(65 + s.row)}${s.number}')
            .toList(),
        totalPrice: _total,
        status: 'confirmed',
        bookingDate: now,
        qrCode: 'BOOKING-${now.millisecondsSinceEpoch}',
      );

      setState(() => _isProcessing = false);

      // Navigate to confirmation screen
      if (!mounted) return;
      
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => BookingConfirmationScreen(
            booking: booking,
          ),
        ),
        (route) => route.isFirst,
      );
    }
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
          'Thanh toán',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: _isProcessing
          ? _buildProcessingView()
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildBookingSummary(),
                        const SizedBox(height: 24),

                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            'Phương thức thanh toán',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ..._paymentMethods.map((method) => _buildPaymentMethod(method)),

                        //FORM NHẬP THẺ (chỉ hiện khi chọn credit card)
                        if (_selectedPaymentMethod == 'credit_card') ...[
                          const SizedBox(height: 24),
                          _buildCreditCardForm(),
                        ],

                        //MOCK QR CODE (khi chọn MoMo/ZaloPay)
                        if (_selectedPaymentMethod == 'momo' || _selectedPaymentMethod == 'zalopay') ...[
                          const SizedBox(height: 24),
                          _buildQRPayment(),
                        ],

                        const SizedBox(height: 24),
                        _buildPriceBreakdown(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),

                _buildPaymentButton(),
              ],
            ),
    );
  }

  Widget _buildProcessingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 80,
            height: 80,
            child: CircularProgressIndicator(
              color: Color(AppConstants.accentColor),
              strokeWidth: 6,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Đang xử lý thanh toán...',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreditCardForm() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thông tin thẻ',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            
            // Card Number
            TextFormField(
              controller: _cardNumberController,
              style: GoogleFonts.poppins(color: Colors.white),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
                _CardNumberFormatter(),
              ],
              decoration: InputDecoration(
                labelText: 'Số thẻ',
                labelStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
                hintText: '1234 5678 9012 3456',
                hintStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor).withOpacity(0.5)),
                filled: true,
                fillColor: Color(AppConstants.primaryColor),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: Icon(Icons.credit_card, color: Color(AppConstants.accentColor)),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Vui lòng nhập số thẻ';
                }
                if (value.replaceAll(' ', '').length < 16) {
                  return 'Số thẻ không hợp lệ';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Card Holder
            TextFormField(
              controller: _cardHolderController,
              style: GoogleFonts.poppins(color: Colors.white),
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Tên chủ thẻ',
                labelStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
                hintText: 'NGUYEN VAN A',
                hintStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor).withOpacity(0.5)),
                filled: true,
                fillColor: Color(AppConstants.primaryColor),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: Icon(Icons.person_outline, color: Color(AppConstants.accentColor)),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Vui lòng nhập tên chủ thẻ';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Expiry & CVV
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _expiryController,
                    style: GoogleFonts.poppins(color: Colors.white),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                      _ExpiryDateFormatter(),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Ngày hết hạn',
                      labelStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
                      hintText: 'MM/YY',
                      hintStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor).withOpacity(0.5)),
                      filled: true,
                      fillColor: Color(AppConstants.primaryColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Nhập MM/YY';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _cvvController,
                    style: GoogleFonts.poppins(color: Colors.white),
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    decoration: InputDecoration(
                      labelText: 'CVV',
                      labelStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor)),
                      hintText: '123',
                      hintStyle: GoogleFonts.poppins(color: Color(AppConstants.greyColor).withOpacity(0.5)),
                      filled: true,
                      fillColor: Color(AppConstants.primaryColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Nhập CVV';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQRPayment() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(Icons.qr_code, size: 150, color: Colors.black87),
                const SizedBox(height: 8),
                Text(
                  'Quét mã QR để thanh toán',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingSummary() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  widget.movie.posterUrl,
                  width: 60,
                  height: 90,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 60,
                      height: 90,
                      color: Colors.grey,
                      child: const Icon(Icons.movie, color: Colors.white),
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    _buildInfoRow(Icons.location_on, widget.cinema.name),
                    const SizedBox(height: 4),
                    _buildInfoRow(Icons.calendar_today, _formattedDate),
                    const SizedBox(height: 4),
                    _buildInfoRow(Icons.access_time, widget.showtime.time),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ghế',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Color(AppConstants.greyColor),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _seatsString,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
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
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Color(AppConstants.greyColor)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Color(AppConstants.greyColor),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethod(Map<String, dynamic> method) {
    final isSelected = _selectedPaymentMethod == method['id'];

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = method['id'];
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Color(AppConstants.secondaryColor),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Color(AppConstants.accentColor)
                : Colors.white.withOpacity(0.1),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Color(AppConstants.accentColor).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                method['icon'],
                color: Color(AppConstants.accentColor),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method['name'],
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    method['subtitle'],
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Color(AppConstants.greyColor),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: Color(AppConstants.accentColor),
                size: 24,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceBreakdown() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildPriceRow('Tạm tính', _subtotal),
          const SizedBox(height: 12),
          _buildPriceRow('Phí dịch vụ', _serviceFee),
          const SizedBox(height: 12),
          Divider(color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tổng cộng',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                '\$${_total.toStringAsFixed(2)}',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(AppConstants.accentColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, double amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: Color(AppConstants.greyColor),
          ),
        ),
        Text(
          '\$${amount.toStringAsFixed(2)}',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentButton() {
    return Container(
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
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : _processPayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(AppConstants.accentColor),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              disabledBackgroundColor: Colors.grey,
            ),
            child: Text(
              'Thanh toán \$${_total.toStringAsFixed(2)}',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//Formatter cho Card Number (thêm khoảng trắng)
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      if ((i + 1) % 4 == 0 && i + 1 != text.length) {
        buffer.write(' ');
      }
    }
    
    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: buffer.length),
    );
  }
}

//Formatter cho Expiry Date (thêm dấu /)
class _ExpiryDateFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll('/', '');
    
    if (text.length > 2) {
      return TextEditingValue(
        text: '${text.substring(0, 2)}/${text.substring(2)}',
        selection: TextSelection.collapsed(offset: text.length > 2 ? text.length + 1 : text.length),
      );
    }
    
    return newValue;
  }
}