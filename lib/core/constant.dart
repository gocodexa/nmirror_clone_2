import '../models/model_movie.dart';

class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://api.pdftoolcenter.com/api/v1/trailers?type=hitv';

  static const Duration timeout = Duration(seconds: 20);
}


// Paste ONLY the class below into the file where your HitvFilter already lives
// (it looks like core/constant.dart). Make sure that file imports your Hitv model:
// import '../models/model_movie.dart';

// Paste ONLY the class below into the file where your HitvFilter already lives
// (it looks like core/constant.dart). Make sure that file imports your Hitv model:
// import '../models/model_movie.dart';

class HitvFilter {
  HitvFilter._();

  // Removes repeated titles (same title + year).
  static List<Hitv> unique(List<Hitv> items) {
    final seen = <String>{};
    return items.where((h) {
      final title = '${h.title ?? ''}'.trim().toLowerCase();
      // fall back to the poster URL if a title is missing
      final key =
      title.isEmpty ? (h.posterUrl ?? '') : '$title|${h.year ?? ''}';
      if (key.isEmpty) return true; // can't tell, keep it
      return seen.add(key); // false if already seen -> dropped
    }).toList();
  }

  // Top tabs: Trending, Movie, Anime, Cricket, TV, Series, Music
  static List<Hitv> byTab(List<Hitv> items, String tab) {
    final t = tab.trim().toLowerCase();

    bool Function(Hitv) test;
    switch (t) {
      case 'trending':
      // 1) items marked "trending" by the API come first
      // 2) then the rest, so we always reach 30 (any type)
      // inside each group: highest rating first, then newest year
        int byScore(Hitv a, Hitv b) {
          final r = (b.rating ?? 0).compareTo(a.rating ?? 0);
          return r != 0 ? r : (b.year ?? 0).compareTo(a.year ?? 0);
        }

        final marked = items.where((h) => _inSections(h, ['trending'])).toList()
          ..sort(byScore);
        final rest = items.where((h) => !_inSections(h, ['trending'])).toList()
          ..sort(byScore);
        return [...marked, ...rest].take(30).toList();

      case 'movie':
      case 'movies':
        test = (h) => _typeHas(h, ['movie', 'film']);
        break;

      case 'anime':
        test = (h) =>
        _typeHas(h, ['anime']) ||
            _inGenres(h, ['anime', 'animation']) ||
            _inSections(h, ['anime']);
        break;

      case 'cricket':
        test = (h) =>
        _inGenres(h, ['cricket', 'sport']) ||
            _inSections(h, ['cricket', 'sport']) ||
            '${h.title}'.toLowerCase().contains('cricket');
        break;

      case 'tv':
        test = (h) => _typeHas(h, ['tv', 'show']) || _inSections(h, ['tv']);
        break;

      case 'series':
        test = (h) => _typeHas(h, ['series']) || _inSections(h, ['series']);
        break;

      case 'music':
        test = (h) =>
        _typeHas(h, ['music']) ||
            _inGenres(h, ['music']) ||
            _inSections(h, ['music']);
        break;

      default:
      // 'LIVE 1.1' or any unknown tab -> no filtering
        return items;
    }

    return items.where(test).toList();
  }

  // Category chips: All, Action, Romance, Comedy, Horror
  static List<Hitv> byGenre(List<Hitv> items, String genre) {
    if (genre == 'All') return items;
    final g = genre.trim().toLowerCase();
    return items
        .where((h) => h.genres.any((x) => x.toString().trim().toLowerCase() == g))
        .toList();
  }

  // Helpers
  static bool _typeHas(Hitv h, List<String> keys) {
    final type = (h.type ?? '').toLowerCase();
    return keys.any(type.contains);
  }

  static bool _inGenres(Hitv h, List<String> keys) {
    return h.genres.any((g) {
      final lg = g.toLowerCase();
      return keys.any(lg.contains);
    });
  }

  static bool _inSections(Hitv h, List<String> keys) {
    return h.sections.any((s) {
      final ls = s.toLowerCase();
      return keys.any(ls.contains);
    });
  }
}