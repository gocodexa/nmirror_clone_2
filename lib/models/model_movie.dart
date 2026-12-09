// ============================================================================
// RESPONSE MODEL
// {
//   success, cached,
//   data: { appName, packageName, unique_id, category, status,
//           adx: {...}, qureka: {...}, <movie list> }
// }
// ============================================================================
class ModelDataModel {
  ModelDataModel({
    required this.success,
    required this.cached,
    required this.data,
  });

  final bool? success;
  final bool? cached;
  final Data? data;

  factory ModelDataModel.fromJson(Map<String, dynamic> json) {
    return ModelDataModel(
      success: json["success"],
      cached: json["cached"],
      data: json["data"] is Map
          ? Data.fromJson(Map<String, dynamic>.from(json["data"]))
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    "success": success,
    "cached": cached,
    "data": data?.toJson(),
  };
}

class Data {
  Data({
    required this.appName,
    required this.packageName,
    required this.uniqueId,
    required this.category,
    required this.status,
    required this.adx,
    required this.qureka,
    this.hitv = const [],
  });

  final String? appName;
  final String? packageName;
  final String? uniqueId;
  final String? category;
  final String? status;
  final Adx? adx;
  final Qureka? qureka;

  /// Movie / trailer list from the same response.
  final List<Hitv> hitv;

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      appName: json["appName"]?.toString(),
      packageName: json["packageName"]?.toString(),
      uniqueId: json["unique_id"]?.toString(),
      category: json["category"]?.toString(),
      status: json["status"]?.toString(),
      adx: json["adx"] is Map
          ? Adx.fromJson(Map<String, dynamic>.from(json["adx"]))
          : null,
      qureka: json["qureka"] is Map
          ? Qureka.fromJson(Map<String, dynamic>.from(json["qureka"]))
          : null,
      hitv: _parseHitv(json),
    );
  }

  /// Finds the movie list inside `data`. Known key names are tried first;
  /// otherwise the first list of objects is used. If your API uses a
  /// different key, add it to [preferred].
  static List<Hitv> _parseHitv(Map<String, dynamic> json) {
    const preferred = [
      'hitv', 'trailers', 'movies', 'videos', 'items', 'list', 'results',
    ];

    List? raw;
    for (final k in preferred) {
      if (json[k] is List) {
        raw = json[k] as List;
        break;
      }
    }
    if (raw == null) {
      for (final e in json.entries) {
        final v = e.value;
        if (v is List && v.isNotEmpty && v.first is Map) {
          raw = v;
          break;
        }
      }
    }
    if (raw == null) return const [];

    return raw
        .whereType<Map>()
        .map((e) => Hitv.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Map<String, dynamic> toJson() => {
    "appName": appName,
    "packageName": packageName,
    "unique_id": uniqueId,
    "category": category,
    "status": status,
    "adx": adx?.toJson(),
    "qureka": qureka?.toJson(),
    "hitv": hitv.map((e) => e.toJson()).toList(),
  };
}

class Adx {
  Adx({required this.enabled, required this.ads});

  final bool? enabled;
  final Ads? ads;

  factory Adx.fromJson(Map<String, dynamic> json) {
    return Adx(
      enabled: _bool(json["enabled"]),
      ads: json["ads"] is Map
          ? Ads.fromJson(Map<String, dynamic>.from(json["ads"]))
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    "enabled": enabled,
    "ads": ads?.toJson(),
  };
}

class Ads {
  Ads({
    required this.appOpen,
    required this.banner,
    required this.interstitial,
    required this.native,
    required this.nativeVideo,
    required this.rectangle,
    required this.rewarded,
    required this.rewardedInterstitial,
  });

  final String? appOpen;
  final String? banner;
  final String? interstitial;
  final String? native;
  final String? nativeVideo;
  final String? rectangle;
  final String? rewarded;
  final String? rewardedInterstitial;

  factory Ads.fromJson(Map<String, dynamic> json) {
    return Ads(
      appOpen: json["appOpen"]?.toString(),
      banner: json["banner"]?.toString(),
      interstitial: json["interstitial"]?.toString(),
      native: json["native"]?.toString(),
      nativeVideo: json["nativeVideo"]?.toString(),
      rectangle: json["rectangle"]?.toString(),
      rewarded: json["rewarded"]?.toString(),
      rewardedInterstitial: json["rewardedInterstitial"]?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    "appOpen": appOpen,
    "banner": banner,
    "interstitial": interstitial,
    "native": native,
    "nativeVideo": nativeVideo,
    "rectangle": rectangle,
    "rewarded": rewarded,
    "rewardedInterstitial": rewardedInterstitial,
  };
}

class Qureka {
  Qureka({required this.enabled, required this.qurekaUrl});

  final bool? enabled;
  final String? qurekaUrl;

  factory Qureka.fromJson(Map<String, dynamic> json) {
    return Qureka(
      enabled: _bool(json["enabled"]),
      qurekaUrl: json["qurekaUrl"]?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    "enabled": enabled,
    "qurekaUrl": qurekaUrl,
  };
}

// ============================================================================
// MOVIE ITEM (built from how your screens use it)
// ============================================================================
class Hitv {
  Hitv({
    this.title,
    this.description,
    this.type,
    this.genres = const [],
    this.rating,
    this.sections = const [],
    this.posterUrl,
    this.trailerUrl,
    this.year,
    this.country,
  });

  final String? title;
  final String? description;
  final String? type;
  final List<String> genres;
  final double? rating;
  final List<String> sections;
  final String? posterUrl;
  final String? trailerUrl;
  final int? year;
  final String? country;

  // The first key in every list is the one toJson() writes (cache round-trip).
  // The others are alternative names your API might use.
  factory Hitv.fromJson(Map<String, dynamic> json) {
    return Hitv(
      title: _str(_pick(json, ['title', 'name'])),
      description: _str(_pick(json, ['description', 'overview', 'plot'])),
      type: _str(_pick(json, ['type', 'category'])),
      genres: _strList(_pick(json, ['genres', 'genre'])),
      rating: _double(_pick(json, ['rating', 'imdb', 'imdbRating'])),
      sections: _strList(_pick(json, ['sections', 'section', 'tags'])),
      posterUrl: _str(_pick(
          json, ['posterUrl', 'poster_url', 'poster', 'image', 'thumbnail'])),
      trailerUrl: _str(_pick(json, [
        'trailerUrl', 'trailer_url', 'trailer', 'videoUrl', 'video_url', 'url'
      ])),
      year: _int(_pick(json, ['year', 'releaseYear', 'release_year'])),
      country: _str(_pick(json, ['country', 'region'])),
    );
  }

  Map<String, dynamic> toJson() => {
    "title": title,
    "description": description,
    "type": type,
    "genres": genres,
    "rating": rating,
    "sections": sections,
    "posterUrl": posterUrl,
    "trailerUrl": trailerUrl,
    "year": year,
    "country": country,
  };
}

// ---------------------------------------------------------------------------
// Safe parsing helpers (an API value may be an int, a String or null)
// ---------------------------------------------------------------------------
dynamic _pick(Map<String, dynamic> json, List<String> keys) {
  for (final k in keys) {
    final v = json[k];
    if (v != null) return v;
  }
  return null;
}

String? _str(Object? v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

double? _double(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}

int? _int(Object? v) {
  if (v is num) return v.toInt();
  if (v is String) {
    final s = v.trim();
    return int.tryParse(s) ??
        int.tryParse(RegExp(r'\d{4}').firstMatch(s)?.group(0) ?? '');
  }
  return null;
}

bool? _bool(Object? v) {
  if (v is bool) return v;
  if (v is String) return v.toLowerCase() == 'true';
  if (v is num) return v != 0;
  return null;
}

List<String> _strList(Object? v) {
  if (v is List) {
    return v
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  if (v is String) {
    return v
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return const [];
}