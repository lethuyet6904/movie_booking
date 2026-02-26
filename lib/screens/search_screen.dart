import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../constants/app_constants.dart';
import 'movie_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TMDBService _tmdbService = TMDBService();
  final TextEditingController _searchController = TextEditingController();
  List<Movie> _allMovies = [];
  List<Movie> _searchResults = [];
  bool _isLoading = false;
  bool _hasSearched = false;
  String _selectedFilter = 'Tất cả';
  final List<String> _filters = ['Tất cả', 'Đang chiếu', 'Sắp chiếu'];

  @override
  void initState() {
    super.initState();
    _loadAllMovies();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllMovies() async {
    if (!mounted) return; // THÊM: Kiểm tra mounted trước khi setState
    
    setState(() => _isLoading = true);
    
    try {
      final nowPlaying = await _tmdbService.getNowPlayingMovies();
      final upcoming = await _tmdbService.getUpcomingMovies();
      
      // Thêm tag để phân biệt
      for (var movie in nowPlaying) {
        movie.isNowPlaying = true;
      }
      for (var movie in upcoming) {
        movie.isNowPlaying = false;
      }
      
      if (!mounted) return; // THÊM: Kiểm tra mounted trước khi setState
      
      setState(() {
        _allMovies = [...nowPlaying, ...upcoming];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return; // THÊM: Kiểm tra mounted
      
      setState(() => _isLoading = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi tải dữ liệu: $e')),
      );
    }
  }

  void _performSearch(String query) {
    if (!mounted) return; // THÊM: Kiểm tra mounted
    
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
      });
      return;
    }

    setState(() {
      _hasSearched = true;
      
      // Lọc theo từ khóa
      var results = _allMovies.where((movie) {
        return movie.title.toLowerCase().contains(query.toLowerCase());
      }).toList();
      
      // Lọc theo category
      if (_selectedFilter == 'Đang chiếu') {
        results = results.where((movie) => movie.isNowPlaying).toList();
      } else if (_selectedFilter == 'Sắp chiếu') {
        results = results.where((movie) => !movie.isNowPlaying).toList();
      }
      
      _searchResults = results;
    });
  }

  void _changeFilter(String filter) {
    if (!mounted) return; // THÊM: Kiểm tra mounted
    
    setState(() {
      _selectedFilter = filter;
    });
    _performSearch(_searchController.text);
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
          'Tìm kiếm phim',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _performSearch,
              autofocus: true,
              style: GoogleFonts.poppins(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Nhập tên phim...',
                hintStyle: GoogleFonts.poppins(
                  color: Color(AppConstants.greyColor),
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(AppConstants.greyColor),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.clear,
                          color: Color(AppConstants.greyColor),
                        ),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Color(AppConstants.secondaryColor),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),
          ),

          // Filter Chips
          if (_hasSearched)
            Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(
                        filter,
                        style: GoogleFonts.poppins(
                          color: isSelected ? Colors.white : Color(AppConstants.greyColor),
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) _changeFilter(filter);
                      },
                      backgroundColor: Color(AppConstants.secondaryColor),
                      selectedColor: Color(AppConstants.accentColor),
                      checkmarkColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  );
                },
              ),
            ),

          // Results count
          if (_hasSearched && _searchResults.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Tìm thấy ${_searchResults.length} kết quả',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Color(AppConstants.greyColor),
                  ),
                ),
              ),
            ),

          // Results
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(AppConstants.accentColor),
        ),
      );
    }

    if (!_hasSearched) {
      return _buildPopularMovies();
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.movie_filter_outlined,
              size: 80,
              color: Color(AppConstants.greyColor).withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Không tìm thấy phim nào',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Thử tìm với từ khóa khác',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Color(AppConstants.greyColor),
              ),
            ),
          ],
        ),
      );
    }

    return _buildSearchResults();
  }

  Widget _buildPopularMovies() {
    final popularMovies = _allMovies.take(10).toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Phim phổ biến',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.65,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: popularMovies.length,
            itemBuilder: (context, index) {
              return _buildMovieCard(popularMovies[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResults() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        return _buildMovieCard(_searchResults[index]);
      },
    );
  }

  Widget _buildMovieCard(Movie movie) {
    final imageUrl = movie.posterPath ?? '';
    
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailScreen(movie: movie),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Color(AppConstants.secondaryColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poster
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Color(AppConstants.secondaryColor),
                        child: const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Color(AppConstants.secondaryColor),
                        child: const Icon(Icons.movie, color: Colors.white),
                      ),
                    ),
                  ),
                  // Rating badge
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star,
                            color: Colors.amber,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            movie.voteAverage.toStringAsFixed(1),
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    movie.releaseYear,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Color(AppConstants.greyColor),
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
}

// Extension để thêm thuộc tính isNowPlaying vào Movie
extension MovieExtension on Movie {
  static final Map<int, bool> _nowPlayingMap = {};
  
  bool get isNowPlaying => _nowPlayingMap[id] ?? true;
  set isNowPlaying(bool value) => _nowPlayingMap[id] = value;
}