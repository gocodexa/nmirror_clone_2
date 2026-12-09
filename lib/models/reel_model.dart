/// Lightweight model parsed from each raw reel map returned by the API.
class ReelModel {
  const ReelModel({
    required this.videoUrl,
    this.title,
    this.description,
    this.thumbnail,
    this.likes,
    this.views,
    this.duration,
    this.author,
  });

  final String videoUrl;
  final String? title;
  final String? description;
  final String? thumbnail;
  final int? likes;
  final int? views;
  final String? duration;
  final String? author;

  factory ReelModel.fromMap(Map<dynamic, dynamic> map) {
    // Normalise: some APIs snake_case, some camelCase
    String? _str(String key) {
      final v = map[key];
      return (v != null && '$v'.trim().isNotEmpty) ? '$v'.trim() : null;
    }

    int? _int(String key) {
      final v = map[key];
      if (v == null) return null;
      return int.tryParse('$v');
    }

    // videoUrl can live under many keys
    final videoUrl = _str('videoUrl') ??
        _str('video_url') ??
        _str('url') ??
        _str('video') ??
        _str('src') ??
        '';

    return ReelModel(
      videoUrl: videoUrl,
      title: _str('title') ?? _str('name'),
      description: _str('description') ?? _str('desc') ?? _str('caption'),
      thumbnail: _str('thumbnail') ??
          _str('poster') ??
          _str('posterUrl') ??
          _str('poster_url') ??
          _str('image'),
      likes: _int('likes') ?? _int('like_count'),
      views: _int('views') ?? _int('view_count'),
      duration: _str('duration'),
      author: _str('author') ??
          _str('channel') ??
          _str('user') ??
          _str('username'),
    );
  }

  bool get hasVideo => videoUrl.isNotEmpty;
}

