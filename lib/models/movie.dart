class Movie {
  final int id;
  final String title;
  final String overview;
  final String? posterPath;
  final String? backdropPath;
  final double voteAverage;
  final String releaseDate;
  final List<int> genreIds;
  final String? runtime;
  final String? genre;
  
  String? vietnameseOverview;

  Movie({
    required this.id,
    required this.title,
    required this.overview,
    this.posterPath,
    this.backdropPath,
    required this.voteAverage,
    required this.releaseDate,
    this.genreIds = const [],
    this.runtime,
    this.genre,
    this.vietnameseOverview,
  });

  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: json['id'] ?? 0,
      title: json['title'] ?? 'Unknown',
      overview: json['overview'] ?? json['plot'] ?? '',
      posterPath: json['poster_path'] ?? json['poster'],
      backdropPath: json['backdrop_path'] ?? json['poster'],
      voteAverage: (json['vote_average'] ?? json['imdbRating'] ?? 0).toDouble(),
      releaseDate: json['release_date'] ?? json['year'] ?? '',
      genreIds: List<int>.from(json['genre_ids'] ?? []),
      runtime: json['runtime']?.toString(), // Chuyển sang String
      genre: json['genre'],
    );
  }

  String get posterUrl => posterPath ?? 'https://via.placeholder.com/500x750?text=No+Image';
  String get backdropUrl => backdropPath ?? 'https://via.placeholder.com/500x750?text=No+Image';
  String get releaseYear => releaseDate;
  String get displayOverview => vietnameseOverview ?? overview;

  String get displayRuntime {
    if (runtime == null || runtime!.isEmpty) return 'N/A';

    final runtimeStr = runtime!.replaceAll(RegExp(r'[^\d]'), '');
    final minutes = int.tryParse(runtimeStr);
    
    if (minutes == null || minutes == 0) return 'N/A';
    
    if (minutes < 60) {
      return '${minutes}m';
    } else {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
    }
  }

  List<String> get genres {
    if (genre == null || genre!.isEmpty) return [];
    return genre!.split(',').map((g) => g.trim()).where((g) => g.isNotEmpty).toList();
  }

  bool hasGenre(String genreName) {
    if (genre == null || genre!.isEmpty) return false;
    
    final searchGenre = genreName.toLowerCase().trim();
    final movieGenres = genre!.toLowerCase();
    
    // Tách và so sánh từng thể loại
    final genreList = movieGenres.split(',').map((g) => g.trim());
    return genreList.any((g) => g == searchGenre || g.contains(searchGenre));
  }

  Movie copyWith({
    int? id,
    String? title,
    String? overview,
    String? posterPath,
    String? backdropPath,
    double? voteAverage,
    String? releaseDate,
    List<int>? genreIds,
    String? runtime,
    String? genre,
    String? vietnameseOverview,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      overview: overview ?? this.overview,
      posterPath: posterPath ?? this.posterPath,
      backdropPath: backdropPath ?? this.backdropPath,
      voteAverage: voteAverage ?? this.voteAverage,
      releaseDate: releaseDate ?? this.releaseDate,
      genreIds: genreIds ?? this.genreIds,
      runtime: runtime ?? this.runtime,
      genre: genre ?? this.genre,
      vietnameseOverview: vietnameseOverview ?? this.vietnameseOverview,
    );
  }

  @override
  String toString() {
    return 'Movie(id: $id, title: $title, genre: $genre, runtime: $runtime)';
  }
}