class StudioContent {
  final String id;
  final String title;
  final String poster;
  final String? banner;
  final String? description;

  // API "sections" -> category
  final String? category;

  final String? badge;
  final String views;
  final String? watchUrl;

  final int? duration;
  final String? genre;

  final String? type;
  final int? year;
  final String? country;
  final double? rating;
  final List<String> genres;

  const StudioContent({
    required this.id,
    required this.title,
    required this.poster,
    this.banner,
    this.description,
    this.category,
    this.badge,
    this.views = '',
    this.watchUrl,
    this.duration,
    this.genre,
    this.type,
    this.year,
    this.country,
    this.rating,
    this.genres = const [],
  });

  factory StudioContent.fromJson(
      Map<String, dynamic> json,
      ) {
    final String title = _string(
      json['title'] ??
          json['name'] ??
          json['movie_name'] ??
          'Untitled',
    );

    final String poster = _string(
      json['poster_url'] ??
          json['poster'] ??
          json['image'] ??
          json['thumbnail'] ??
          json['image_url'],
    );

    // API has:
    // "sections": ["K-drama"]
    final List<String> sections =
    _stringList(json['sections']);

    // API does not provide ID.
    // Create stable ID from title + poster.
    final String generatedId =
        '$title|$poster';

    final double? rating =
    _doubleValue(json['rating']);

    return StudioContent(
      id: _string(
        json['id'] ??
            json['_id'] ??
            json['content_id'] ??
            generatedId,
      ),

      title: title,

      poster: poster,

      banner: _nullableString(
        json['banner'] ??
            json['banner_url'] ??
            json['cover'] ??
            json['cover_url'],
      ),

      description: _nullableString(
        json['description'] ??
            json['desc'],
      ),

      category: sections.isNotEmpty
          ? sections.first
          : _nullableString(
        json['category'] ??
            json['section'],
      ),

      badge: _nullableString(
        json['badge'] ??
            json['label'],
      ),

      views: _string(
        json['views'] ??
            json['view_count'] ??
            json['total_views'] ??
            '',
      ),

      // API uses trailer_url
      watchUrl: _nullableString(
        json['trailer_url'] ??
            json['watch_url'] ??
            json['video_url'] ??
            json['url'] ??
            json['play_url'],
      ),

      duration: _intValue(
        json['duration'] ??
            json['duration_seconds'],
      ),

      genre: sections.isNotEmpty
          ? sections.first
          : _nullableString(
        json['genre'],
      ),

      type: _nullableString(
        json['type'],
      ),

      year: _intValue(
        json['year'],
      ),

      country: _nullableString(
        json['country'],
      ),

      rating: rating,

      genres: _stringList(
        json['genres'],
      ),
    );
  }

  static String _string(
      dynamic value, {
        String fallback = '',
      }) {
    if (value == null) return fallback;

    return value.toString();
  }

  static String? _nullableString(
      dynamic value,
      ) {
    if (value == null) return null;

    final String result =
    value.toString().trim();

    if (result.isEmpty) {
      return null;
    }

    return result;
  }

  static int? _intValue(
      dynamic value,
      ) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    return int.tryParse(
      value.toString(),
    );
  }

  static double? _doubleValue(
      dynamic value,
      ) {
    if (value == null) {
      return null;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
      value.toString(),
    );
  }

  static List<String> _stringList(
      dynamic value,
      ) {
    if (value is List) {
      return value
          .map(
            (e) => e.toString(),
      )
          .where(
            (e) => e.trim().isNotEmpty,
      )
          .toList();
    }

    if (value is String &&
        value.trim().isNotEmpty) {
      return [value];
    }

    return [];
  }
}