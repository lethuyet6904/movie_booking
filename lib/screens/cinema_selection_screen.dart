import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/movie.dart';
import '../models/booking_models.dart';
import '../constants/app_constants.dart';
import 'showtime_selection_screen.dart';

class CinemaSelectionScreen extends StatefulWidget {
  final Movie movie;

  const CinemaSelectionScreen({super.key, required this.movie});

  @override
  State<CinemaSelectionScreen> createState() => _CinemaSelectionScreenState();
}

class _CinemaSelectionScreenState extends State<CinemaSelectionScreen> {
  final List<Cinema> _cinemas = [
    Cinema(
      id: '1',
      name: 'CGV Vincom',
      address: '191 Bà Triệu, Hai Bà Trưng, Hà Nội',
      distance: '2.5 km',
      facilities: ['3D', 'IMAX', 'Gold Class'],
    ),
    Cinema(
      id: '2',
      name: 'Lotte Cinema',
      address: '54 Liễu Giai, Ba Đình, Hà Nội',
      distance: '3.2 km',
      facilities: ['3D', '4DX', 'Luxury'],
    ),
    Cinema(
      id: '3',
      name: 'Galaxy Cinema',
      address: '116 Nguyễn Du, Hai Bà Trưng, Hà Nội',
      distance: '4.1 km',
      facilities: ['2D', '3D', 'Premium'],
    ),
    Cinema(
      id: '4',
      name: 'BHD Star Cineplex',
      address: '3 Phạm Hùng, Nam Từ Liêm, Hà Nội',
      distance: '5.8 km',
      facilities: ['3D', 'IMAX', 'Dolby Atmos'],
    ),
  ];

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
          'Chọn rạp chiếu',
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
          // Movie Info Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(AppConstants.secondaryColor),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    widget.movie.posterUrl,
                    width: 60,
                    height: 90,
                    fit: BoxFit.cover,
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
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            widget.movie.voteAverage.toStringAsFixed(1),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Color(AppConstants.greyColor),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            widget.movie.releaseYear,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Color(AppConstants.greyColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Cinema List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _cinemas.length,
              itemBuilder: (context, index) {
                return _buildCinemaCard(_cinemas[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCinemaCard(Cinema cinema) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ShowtimeSelectionScreen(
              movie: widget.movie,
              cinema: cinema,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Color(AppConstants.secondaryColor),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Color(AppConstants.accentColor).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.local_movies,
                    color: Color(AppConstants.accentColor),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cinema.name,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: Color(AppConstants.greyColor),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            cinema.distance,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Color(AppConstants.greyColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white54,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              cinema.address,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Color(AppConstants.greyColor),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cinema.facilities.map((facility) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Color(AppConstants.accentColor).withOpacity(0.3),
                    ),
                  ),
                  child: Text(
                    facility,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Color(AppConstants.accentColor),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}