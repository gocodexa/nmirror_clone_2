import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../repository/firebase_ad_config.dart';
import '../models/model_movie.dart'; // contains Qureka (adjust path if needed)
import 'package:shared_preferences/shared_preferences.dart';

void _log(Object message) {
  if (kDebugMode) {
    // ignore: avoid_print
    print('[AdConfig] $message');
  }
}

/// Ad unit IDs returned by the ads API for this app.
///
/// NO CACHING: config is always fetched fresh on every app launch.
/// If the API fails (any HTTP error, timeout, or invalid response),
/// ALL ids are null — AdX ads are silently skipped and Qureka
/// fallback is triggered for interstitial / rewarded interstitial.
class AdConfig {
  // =========================================================
  // API
  // =========================================================

  static const String packageName = 'com.nmirrormovieclone2';

  static const String adsApiUrl =
      'https://adminapi.recruitagroup.com/api/new-public/config/com.nmirrormovieclone2';

  // Cache key kept ONLY to clear any previously stored stale data.
  static const String _cacheKey = 'ads_config_json';

  final String? appOpen;
  final String? banner;
  final String? interstitial;
  final String? native;
  final String? nativeVideo;
  final String? rectangle;
  final String? rewarded;
  final String? rewardedInterstitial;

  const AdConfig({
    this.appOpen,
    this.banner,
    this.interstitial,
    this.native,
    this.nativeVideo,
    this.rectangle,
    this.rewarded,
    this.rewardedInterstitial,
  });

  /// Empty config — all ids null. Used when the API fails.
  /// AdX ads will not load; Qureka fallback handles interstitial/rewarded.
  static const AdConfig empty = AdConfig();

  factory AdConfig.fromAds(Map<String, dynamic> ads) {
    String? read(String key) {
      final dynamic value = ads[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    return AdConfig(
      appOpen: read('appOpen'),
      banner: read('banner'),
      interstitial: read('interstitial'),
      native: read('native'),
      nativeVideo: read('nativeVideo'),
      rectangle: read('rectangle'),
      rewarded: read('rewarded'),
      rewardedInterstitial: read('rewardedInterstitial'),
    );
  }

  /// True when the interstitial id is null or empty.
  bool get isInterstitialMissing =>
      interstitial == null || interstitial!.isEmpty;

  /// True when the rewarded interstitial id is null or empty.
  bool get isRewardedInterstitialMissing =>
      rewardedInterstitial == null || rewardedInterstitial!.isEmpty;

  // =========================================================
  // PARSE  (FIXED: now reads data.adx.ads)
  // =========================================================

  static AdConfig? _parse(String body) {
    try {
      final dynamic decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;

      // Unwrap "data" if present.
      final Map<String, dynamic> root = decoded['data'] is Map
          ? Map<String, dynamic>.from(decoded['data'] as Map)
          : decoded;

      // Primary shape: data.adx.{enabled, ads}
      final dynamic adx = root['adx'];
      if (adx is Map) {
        final dynamic enabled = adx['enabled'];
        if (enabled == false || enabled == 'false' || enabled == 0) {
          _log('adx.enabled = false → AdX disabled from server');
          return AdConfig.empty;
        }
        final dynamic ads = adx['ads'];
        if (ads is Map) {
          return AdConfig.fromAds(Map<String, dynamic>.from(ads));
        }
      }

      // Fallback shapes
      if (root['ads'] is Map) {
        return AdConfig.fromAds(
          Map<String, dynamic>.from(root['ads'] as Map),
        );
      }
      if (decoded['ads'] is Map) {
        return AdConfig.fromAds(
          Map<String, dynamic>.from(decoded['ads'] as Map),
        );
      }

      return AdConfig.fromAds(root);
    } catch (e) {
      _log('JSON parse error: $e');
      return null;
    }
  }

  // =========================================================
  // LOAD — always fetches fresh, no cache
  // =========================================================

  static Future<AdConfig> load() async {
    // Clear any stale cache from previous versions so old IDs
    // never accidentally load AdX ads after the API returns 404.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
    } catch (_) {}

    final AdConfig? fetched = await _fetch();

    if (fetched == null) {
      _log('API unavailable — using empty config (no AdX ads will load)');
      _warmUpQureka(); // pre-fetch Qureka URL since AdX will not be used
      return AdConfig.empty;
    }

    return fetched;
  }

  // =========================================================
  // FETCH
  // =========================================================

  static Uri get _requestUrl {
    final String cleanUrl = adsApiUrl.endsWith('/')
        ? adsApiUrl.substring(0, adsApiUrl.length - 1)
        : adsApiUrl;
    return Uri.parse(cleanUrl);
  }

  static Future<AdConfig?> _fetch() async {
    try {
      final Uri url = _requestUrl;
      _log('GET $url');

      final http.Response response = await http
          .get(url, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 8));

      _log('HTTP STATUS: ${response.statusCode}');
      _log('BODY: ${response.body}'); // NEW: see exactly what server sends

      if (response.statusCode != 200) {
        _log(
          '❌ API FAILED: HTTP ${response.statusCode} — all AdX IDs will be null',
        );
        _logFallbackNeeded();
        FirebaseAdConfig.instance.markUnavailableIfNotReady();
        return null;
      }

      // NEW: feed data.qureka into FirebaseAdConfig (independent of AdX).
      _applyQureka(response.body);

      final AdConfig? config = _parse(response.body);
      if (config == null) {
        _log('❌ API response parse failed — all AdX IDs will be null');
        _logFallbackNeeded();
        return null;
      }

      _log('✅ Ads API loaded successfully');
      _logAdUnitStatus(config);

      // If interstitial / rewarded IDs are missing even after a 200 response,
      // warm up Qureka now so it's ready when the trigger fires.
      if (config.isInterstitialMissing ||
          config.isRewardedInterstitialMissing) {
        _warmUpQureka();
      }

      return config;
    } catch (e) {
      _log('❌ API ERROR: $e — all AdX IDs will be null');
      _logFallbackNeeded();
      FirebaseAdConfig.instance.markUnavailableIfNotReady();
      return null;
    }
  }

  static void _logAdUnitStatus(AdConfig config) {
    _log('--- AdX ID STATUS ---');
    _log('appOpen            : ${config.appOpen ?? "❌ MISSING"}');
    _log('banner             : ${config.banner ?? "❌ MISSING"}');
    _log(
      'interstitial       : ${config.interstitial ?? "❌ MISSING → Qureka fallback"}',
    );
    _log('native             : ${config.native ?? "❌ MISSING"}');
    _log('nativeVideo        : ${config.nativeVideo ?? "❌ MISSING"}');
    _log('rectangle          : ${config.rectangle ?? "❌ MISSING"}');
    _log('rewarded           : ${config.rewarded ?? "❌ MISSING"}');
    _log(
      'rewardedInterstitial: ${config.rewardedInterstitial ?? "❌ MISSING → Qureka fallback"}',
    );
    _log('---------------------');
  }

  static void _logFallbackNeeded() {
    _log(
      '⚠️  Interstitial & Rewarded Interstitial: Qureka fallback will be used',
    );
    _log(
      '⚠️  All other AdX ads (banner, native, appOpen, etc.): silently skipped',
    );
  }

  /// Reads `data.qureka` from the API body and hands it to FirebaseAdConfig.
  /// Without this call FirebaseAdConfig stays disabled forever.
  static void _applyQureka(String body) {
    try {
      final dynamic decoded = jsonDecode(body);
      if (decoded is! Map) {
        FirebaseAdConfig.instance.updateFromQureka(null);
        return;
      }

      final dynamic data = decoded['data'];
      final Map root = data is Map ? data : decoded;

      final dynamic q = root['qureka'];
      if (q is Map) {
        final qureka = Qureka.fromJson(Map<String, dynamic>.from(q));
        _log('Qureka from API: enabled=${qureka.enabled}, url=${qureka.qurekaUrl}');
        FirebaseAdConfig.instance.updateFromQureka(qureka);
      } else {
        _log('No "qureka" object found in API response');
        FirebaseAdConfig.instance.updateFromQureka(null);
      }
    } catch (e) {
      _log('Qureka parse error: $e');
      FirebaseAdConfig.instance.markUnavailableIfNotReady();
    }
  }

  /// Warm up Firebase so Qureka URL is ready instantly when needed.
  static void _warmUpQureka() {
    FirebaseAdConfig.instance.prefetch();
  }
}