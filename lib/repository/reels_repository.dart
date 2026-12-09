import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ReelsApiServices {
  static const String _url =
      'https://api.pdftoolcenter.com/api/v1/trailers?type=reels';

  static const String _apiKey =
      r'app_data@cABM@2sprsgHptT2IRA-v4z=$Hy3Zdgh24!&%fc';

  static const String _cacheKey = 'reels_cache_v1';
  static const String _lastFetchKey = 'reels_last_fetch_time';

  static const int _maxAttempts = 3;

  static const Duration _timeout = Duration(seconds: 20);

  // ==========================================================
  // STATIC FALLBACK VIDEO URLs
  //
  // Returned when the API is unreachable AND local cache is
  // empty so the app never crashes with an unhandled exception.
  // ==========================================================

  static const List<String> _kStaticFallbackUrls = [
    'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
    'https://raw.githubusercontent.com/cvg/megaflow/main/assets/apple.mp4',
    'https://raw.githubusercontent.com/cvg/megaflow/main/assets/chamaleon.mp4',
    'https://raw.githubusercontent.com/cvg/megaflow/main/assets/longboard.mp4',
    'https://raw.githubusercontent.com/char0n/ffmpeg-php/master/tests/data/test.mp4',
    'https://raw.githubusercontent.com/w3c/web-platform-tests/master/media-source/mp4/test.mp4',
    'https://raw.githubusercontent.com/flutter/plugins/main/packages/video_player/video_player/example/assets/Butterfly-209.mp4',
  ];

  /// Public getter for static fallback reels
  static List<Map<String, String>> get staticFallbackReels =>
      _kStaticFallbackUrls
          .map((url) => {'videoUrl': url})
          .toList();

  // ==========================================================
  // GET REELS
  //
  // 1. If !forceRefresh and cache is available -> return cached reels
  // 2. Otherwise -> fetch fresh data from API and update cache
  // 3. If API fails -> return cached reels
  // 4. If cache is also empty -> return static fallback
  // ==========================================================

  static Future<List<dynamic>> getReels({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final List<dynamic>? cached = await _loadCache();
      if (cached != null && cached.isNotEmpty) {
        debugPrint('ℹ️ [Reels] Using cached reels (${cached.length} items)');
        return cached;
      }
    }

    try {
      return await fetchFresh();
    } catch (_) {
      final List<dynamic>? cached = await _loadCache();
      if (cached != null && cached.isNotEmpty) {
        debugPrint('ℹ️ [Reels] API failed, using cached reels (${cached.length} items)');
        return cached;
      }

      // Last resort: return static fallback so the app never crashes.
      debugPrint('ℹ️ [Reels] API failed and cache empty — using static fallback videos');
      return staticFallbackReels;
    }
  }

  // ==========================================================
  // FETCH (single attempt)
  // ==========================================================

  static Future<List<dynamic>> _fetch() async {
    final response = await http
        .post(
      Uri.parse(_url),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': _apiKey,
      },
      body: jsonEncode({
        'type': 'reels',
      }),
    )
        .timeout(_timeout);

    debugPrint('========================================');
    debugPrint('TRAILER API STATUS: ${response.statusCode}');
    debugPrint('========================================');

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        'Trailer API Error ${response.statusCode}\n'
            '${response.body}',
      );
    }

    if (response.body.trim().isEmpty) {
      throw Exception(
        'Trailer API returned empty response',
      );
    }

    final dynamic decoded = jsonDecode(response.body);

    // ========================================================
    // DIRECT LIST
    // ========================================================

    if (decoded is List) {
      return decoded;
    }

    // ========================================================
    // MAP RESPONSE
    // ========================================================

    if (decoded is Map<String, dynamic>) {
      const possibleKeys = [
        'data',
        'trailers',
        'reels',
        'results',
        'items',
      ];

      for (final key in possibleKeys) {
        final value = decoded[key];

        if (value is List) {
          return value;
        }
      }

      // ======================================================
      // NESTED DATA
      // ======================================================

      final data = decoded['data'];

      if (data is Map<String, dynamic>) {
        for (final key in possibleKeys) {
          final value = data[key];

          if (value is List) {
            return value;
          }
        }
      }
    }

    throw Exception(
      'Invalid trailer API response format:\n'
          '${response.body}',
    );
  }

  // ==========================================================
  // CACHE & SYNC HELPERS
  // ==========================================================

  /// Checks whether local cache currently has stored reels
  static Future<bool> hasCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_cacheKey);
      return raw != null && raw.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Public loader so ReelsProvider can load cached reels instantly on startup (0 loading time).
  static Future<List<dynamic>?> loadCache() async {
    return _loadCache();
  }

  /// Fetches fresh data from the API (up to 3 attempts) and caches it on success.
  /// Throws an exception if all attempts fail so caller can handle appropriately.
  static Future<List<dynamic>> fetchFresh() async {
    for (int attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        final List<dynamic> list = await _fetch();
        if (list.isNotEmpty) {
          debugPrint('Reels API success: fetched ${list.length} reels');
          await _saveCache(list);
        }
        return list;
      } catch (e) {
        debugPrint('⚠️ Reels API attempt $attempt/$_maxAttempts failed: $e');
        if (attempt < _maxAttempts) {
          await Future.delayed(Duration(seconds: attempt * 2));
        }
      }
    }
    throw Exception('Failed to fetch reels after $_maxAttempts attempts');
  }

  static Future<void> _saveCache(List<dynamic> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(list));
      await prefs.setInt(_lastFetchKey, DateTime.now().millisecondsSinceEpoch);
      debugPrint('✅ Reels cache saved (${list.length} items)');
    } catch (e) {
      debugPrint('⚠️ Reels cache save failed: $e');
    }
  }

  static Future<List<dynamic>?> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final String? raw = prefs.getString(_cacheKey);

      if (raw == null || raw.trim().isEmpty) {
        return null;
      }

      final dynamic decoded = jsonDecode(raw);

      if (decoded is List) {
        return decoded;
      }
    } catch (e) {
      debugPrint('⚠️ Reels cache load failed: $e');
    }

    return null;
  }
}
