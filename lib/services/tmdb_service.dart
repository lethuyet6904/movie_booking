import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/movie.dart';

class TMDBService {
  final String _baseUrl = 'https://fooapi.com/api/movies';

  Future<List<Movie>> getNowPlayingMovies() async {
    try {
      
      final response = await http.get(Uri.parse(_baseUrl)).timeout(
        const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final moviesList = data['data'] as List;
        
        final movies = moviesList.map((json) {
          return Movie(
            id: int.tryParse(json['id'].toString()) ?? 0,
            title: json['title'] ?? 'Unknown',
            overview: json['plot'] ?? '',
            posterPath: json['poster'],
            backdropPath: json['poster'],
            voteAverage: double.tryParse(json['imdbRating']?.toString() ?? '0') ?? 0.0,
            releaseDate: json['year']?.toString() ?? '',
            genreIds: [],
            runtime: json['runtime']?.toString(),
            genre: json['genre'],
          );
        }).toList();

        if (movies.isNotEmpty) {
          print('Sample movie: ${movies[0].title}');
          print('Genre: ${movies[0].genre}');
          print('Runtime: ${movies[0].runtime}');
        }
        
        return movies.take(20).toList();
      } else {
        throw Exception('Failed to load movies: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading now playing movies: $e');
      rethrow;
    }
  }

  // Lấy danh sách phim sắp chiếu
  Future<List<Movie>> getUpcomingMovies() async {
    try {
      
      final response = await http.get(Uri.parse(_baseUrl)).timeout(
        const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final moviesList = data['data'] as List;
        
        final movies = moviesList.map((json) {
          return Movie(
            id: int.tryParse(json['id'].toString()) ?? 0,
            title: json['title'] ?? 'Unknown',
            overview: json['plot'] ?? '',
            posterPath: json['poster'],
            backdropPath: json['poster'],
            voteAverage: double.tryParse(json['imdbRating']?.toString() ?? '0') ?? 0.0,
            releaseDate: json['year']?.toString() ?? '',
            genreIds: [],
            runtime: json['runtime']?.toString(), 
            genre: json['genre'],       
          );
        }).toList();
        
        print('Loaded ${movies.length} upcoming movies');

        return movies.skip(20).take(20).toList();
      } else {
        throw Exception('Failed to load upcoming movies: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading upcoming movies: $e');
      rethrow;
    }
  }

  // Lấy chi tiết 1 phim
  Future<Movie> getMovieDetail(int movieId) async {
    try {
      print('Fetching movie detail for ID: $movieId');
      
      final response = await http.get(Uri.parse(_baseUrl)).timeout(
        const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final moviesList = data['data'] as List;
        final movieJson = moviesList.firstWhere(
          (m) => m['id'].toString() == movieId.toString(),
          orElse: () => throw Exception('Movie not found'),
        );
        
        final movie = Movie(
          id: int.tryParse(movieJson['id'].toString()) ?? 0,
          title: movieJson['title'] ?? 'Unknown',
          overview: movieJson['plot'] ?? '',
          posterPath: movieJson['poster'],
          backdropPath: movieJson['poster'],
          voteAverage: double.tryParse(movieJson['imdbRating']?.toString() ?? '0') ?? 0.0,
          releaseDate: movieJson['year']?.toString() ?? '',
          genreIds: [],
          runtime: movieJson['runtime']?.toString(),
          genre: movieJson['genre'],    
        );
        
        print('Loaded movie: ${movie.title}');
        return movie;
      } else {
        throw Exception('Failed to load movie detail: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading movie detail: $e');
      rethrow;
    }
  }

  // Tìm kiếm phim (nếu cần)
  Future<List<Movie>> searchMovies(String query) async {
    try {
      print('Searching for: $query');

      final allMovies = await getNowPlayingMovies();
      
      final results = allMovies.where((movie) {
        final titleMatch = movie.title.toLowerCase().contains(query.toLowerCase());
        final genreMatch = movie.genre?.toLowerCase().contains(query.toLowerCase()) ?? false;
        return titleMatch || genreMatch;
      }).toList();
      
      print('Found ${results.length} results');
      return results;
    } catch (e) {
      print('Error searching movies: $e');
      return [];
    }
  }

  Future<Set<String>> getAllGenres() async {
    try {
      final nowPlaying = await getNowPlayingMovies();
      final upcoming = await getUpcomingMovies();
      final allMovies = [...nowPlaying, ...upcoming];
      
      final genres = <String>{};
      for (var movie in allMovies) {
        if (movie.genre != null && movie.genre!.isNotEmpty) {
          // Split "Action, Adventure, Sci-Fi" -> ["Action", "Adventure", "Sci-Fi"]
          final movieGenres = movie.genre!.split(',').map((g) => g.trim());
          genres.addAll(movieGenres.where((g) => g.isNotEmpty));
        }
      }
      
      print('Found ${genres.length} unique genres: $genres');
      return genres;
    } catch (e) {
      print('Error getting genres: $e');
      return {};
    }
  }
}