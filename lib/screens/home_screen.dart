import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../services/auth_service.dart';
import '../constants/app_constants.dart';
import 'movie_detail_screen.dart';
import 'search_screen.dart';
import 'profile_screen.dart';
import 'my_tickets_screen.dart';
import 'movie_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TMDBService _tmdbService = TMDBService();
  final AuthService _authService = AuthService();
  final PageController _bannerController = PageController(viewportFraction: 0.85);
  
  List<Movie> _nowPlayingMovies = [];
  List<Movie> _upcomingMovies = [];
  List<String> _genres = [];
  String _selectedGenre = 'Tất cả';
  
  bool _isLoading = true;
  int _currentNavIndex = 0;
  String _userName = 'User';
  int _currentBannerIndex = 0;

  void _onPageChanged() {
    if (!mounted) return;
    
    final page = _bannerController.page;
    if (page != null) {
      final newIndex = page.round();
      if (newIndex != _currentBannerIndex) {
        setState(() {
          _currentBannerIndex = newIndex;
        });
        print('Banner page changed to: $newIndex'); // Debug
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    _bannerController.addListener(_onPageChanged);
  }

  @override
  void dispose() {
    _bannerController.removeListener(_onPageChanged);
    _bannerController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _tmdbService.getNowPlayingMovies(),
        _tmdbService.getUpcomingMovies(),
        _authService.getUserData(),
      ]);

      final userData = results[2] as Map<String, dynamic>?;
      final allMovies = [...results[0] as List<Movie>, ...results[1] as List<Movie>];
      
      final genreSet = <String>{};
      for (var movie in allMovies) {
        if (movie.genre != null && movie.genre!.isNotEmpty) {
          final genres = movie.genre!.split(',').map((g) => g.trim());
          genreSet.addAll(genres.where((g) => g.isNotEmpty));
        }
      }
      
      setState(() {
        _nowPlayingMovies = results[0] as List<Movie>;
        _upcomingMovies = results[1] as List<Movie>;
        _genres = ['Tất cả', ...genreSet.toList()..sort()];
        _userName = userData?['name'] ?? _authService.currentUser?.displayName ?? 'User';
        _isLoading = false;
      });
      
      print('Loaded ${_nowPlayingMovies.length} movies'); // Debug
    } catch (e) {
      setState(() => _isLoading = false);
      print('Error loading data: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Không thể tải dữ liệu. Vui lòng thử lại.'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Thử lại',
              textColor: Colors.white,
              onPressed: _loadData,
            ),
          ),
        );
      }
    }
  }

  List<Movie> _filterMovies(List<Movie> movies) {
    if (_selectedGenre == 'Tất cả') return movies;
    return movies.where((movie) => movie.hasGenre(_selectedGenre)).toList();
  }

  void _onNavTap(int index) {
    if (index == 0) return;
    
    setState(() => _currentNavIndex = index);
    
    if (index == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen()));
    } else if (index == 2) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const MyTicketsScreen()));
    } else if (index == 3) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
    }
    
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _currentNavIndex = 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredNowPlaying = _filterMovies(_nowPlayingMovies);
    final filteredUpcoming = _filterMovies(_upcomingMovies);

    return Scaffold(
      backgroundColor: Color(AppConstants.primaryColor),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(AppConstants.accentColor)))
          : SafeArea(
              child: RefreshIndicator(
                color: Color(AppConstants.accentColor),
                onRefresh: _loadData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildImprovedHeader(),
                      const SizedBox(height: 24),
                      _buildSearchBar(),
                      const SizedBox(height: 24),
                      
                      if (_genres.length > 1) ...[
                        _buildGenreFilter(),
                        const SizedBox(height: 24),
                      ],
                      
                      if (filteredNowPlaying.isNotEmpty) ...[
                        _buildSectionTitle('Phim Nổi Bật'),
                        const SizedBox(height: 16),
                        _buildBannerSlider(filteredNowPlaying),
                        const SizedBox(height: 12),
                        _buildBannerIndicator(filteredNowPlaying.take(5).length),
                        const SizedBox(height: 32),
                      ],

                      _buildSectionHeader('Phim đang chiếu', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Phim đang chiếu',
                              movies: filteredNowPlaying,
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      _buildMovieList(filteredNowPlaying),
                      
                      const SizedBox(height: 32),
                      
                      _buildSectionHeader('Sắp chiếu', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MovieListScreen(
                              title: 'Sắp chiếu',
                              movies: filteredUpcoming,
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      _buildMovieList(filteredUpcoming),
                    ],
                  ),
                ),
              ),
            ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildImprovedHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Xin chào,',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Color(AppConstants.greyColor),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _userName,
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Color(AppConstants.accentColor),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Đặt vé ngay hôm nay',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Color(AppConstants.accentColor),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Color(AppConstants.accentColor).withOpacity(0.3),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(AppConstants.accentColor).withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: 'https://i.pravatar.cc/150?img=12',
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Color(AppConstants.secondaryColor),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Color(AppConstants.secondaryColor),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Color(AppConstants.greyColor).withOpacity(0.1),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(
                  Icons.search,
                  color: Color(AppConstants.greyColor),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Text(
                  'Tìm kiếm phim...',
                  style: GoogleFonts.poppins(
                    color: Color(AppConstants.greyColor),
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenreFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Thể loại',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            scrollDirection: Axis.horizontal,
            itemCount: _genres.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final genre = _genres[index];
              final isSelected = _selectedGenre == genre;
              
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedGenre = genre;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(
                            colors: [
                              Color(AppConstants.accentColor),
                              Color(AppConstants.accentColor).withOpacity(0.8),
                            ],
                          )
                        : null,
                    color: isSelected ? null : Color(AppConstants.secondaryColor),
                    borderRadius: BorderRadius.circular(21),
                    border: isSelected
                        ? Border.all(
                            color: Color(AppConstants.accentColor).withOpacity(0.5),
                            width: 1.5,
                          )
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Color(AppConstants.accentColor).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      genre,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected 
                            ? Colors.white
                            : Color(AppConstants.greyColor),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildBannerSlider(List<Movie> movies) {
    final bannerMovies = movies.take(5).toList();

    if (bannerMovies.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 300,
      child: PageView.builder(
        controller: _bannerController,
        itemCount: bannerMovies.length,
        itemBuilder: (context, index) {
          final movie = bannerMovies[index];
          final imageUrl = movie.posterPath ?? movie.backdropUrl;
          
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => MovieDetailScreen(movie: movie)),
            ),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Color(AppConstants.secondaryColor),
                        child: const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Color(AppConstants.secondaryColor),
                        child: const Icon(Icons.error, color: Colors.white),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.7),
                            Colors.black.withOpacity(0.9),
                          ],
                          stops: const [0.3, 0.7, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      left: 20,
                      right: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            movie.title,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(AppConstants.accentColor),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      movie.voteAverage.toStringAsFixed(1),
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (movie.genre != null) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    movie.genres.take(2).join(', '),
                                    style: GoogleFonts.poppins(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBannerIndicator(int count) {
    print('🔵 Building indicator - Current index: $_currentBannerIndex, Count: $count'); // Debug
    
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (index) {
          final isActive = index == _currentBannerIndex;
          
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: isActive
                  ? Color(AppConstants.accentColor)
                  : Color(AppConstants.greyColor).withOpacity(0.3),
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Color(AppConstants.accentColor).withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Xem tất cả',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Color(AppConstants.accentColor),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: Color(AppConstants.accentColor),
                    size: 12,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMovieList(List<Movie> movies) {
    if (movies.isEmpty) {
      return SizedBox(
        height: 250,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.movie_outlined,
                size: 64,
                color: Color(AppConstants.greyColor).withOpacity(0.5),
              ),
              const SizedBox(height: 16),
              Text(
                "Không có phim $_selectedGenre",
                style: GoogleFonts.poppins(
                  color: Color(AppConstants.greyColor),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return SizedBox(
      height: 290,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: movies.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          return _buildMovieCard(movies[index]);
        },
      ),
    );
  }

  Widget _buildMovieCard(Movie movie) {
    final imageUrl = movie.posterPath ?? '';
    
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MovieDetailScreen(movie: movie)),
        );
      },
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: Color(AppConstants.secondaryColor),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[800],
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[800],
                        child: const Icon(Icons.error, color: Colors.white),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            movie.voteAverage.toStringAsFixed(1),
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: Color(AppConstants.greyColor),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        movie.displayRuntime,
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
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Color(AppConstants.secondaryColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.home, 'Trang chủ', 0),
              _buildNavItem(Icons.search, 'Tìm kiếm', 1),
              _buildNavItem(Icons.confirmation_number, 'Vé của tôi', 2),
              _buildNavItem(Icons.person, 'Tài khoản', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentNavIndex == index;
    
    return InkWell(
      onTap: () => _onNavTap(index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Color(AppConstants.accentColor).withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? Color(AppConstants.accentColor)
                  : Color(AppConstants.greyColor),
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? Color(AppConstants.accentColor)
                    : Color(AppConstants.greyColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}