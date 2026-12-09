import 'dart:convert';

import 'package:flutter/foundation.dart';
import '../core/constant.dart'; // HitvFilter
import '../core/exceptions/api_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/model_movie.dart';
import 'api_repo.dart';
// TODO: fix this path to where your Qureka config file (FirebaseAdConfig) lives
import 'firebase_ad_config.dart';

enum ApiStatus { initial, loading, success, error }

class HitvProvider extends ChangeNotifier {
  HitvProvider({required HitvRepository repository}) : _repository = repository;

  final HitvRepository _repository;

  ApiStatus _status = ApiStatus.initial;
  ModelDataModel? _response;
  String _errorMessage = '';

  /// De-duplicated movie list.
  List<Hitv> _hitvList = [];

  ApiStatus get status => _status;
  ModelDataModel? get response => _response;
  String get errorMessage => _errorMessage;
  List<Hitv> get hitvList => _hitvList;

  // Ad config from the same response
  Adx? get adx => _response?.data?.adx;
  Ads? get ads => _response?.data?.adx?.ads;
  Qureka? get qureka => _response?.data?.qureka;

  static const String _cacheKey = 'hitv_cache_data';
  static const String _lastFetchKey = 'hitv_last_fetch_time';

  bool _fetchedThisSession = false;
  bool _isFetching = false;

  Future<void> fetchHitv({bool forceRefresh = false}) async {
    // Step 1: show cached data first (only if nothing is loaded yet).
    if (_response == null) {
      try {
        final cached = await _readCache();
        if (cached != null) {
          _response = cached;
          _hitvList = HitvFilter.unique(cached.data?.hitv ?? []);
          _status = ApiStatus.success;
          if (cached.data?.qureka != null) {
            FirebaseAdConfig.instance.updateFromQureka(cached.data!.qureka);
          }       notifyListeners();
        }
      } catch (e) {
        debugPrint('Unable to load cached data: $e');
      }
    }

    // Step 2: API once per app open; later only on pull-to-refresh / Retry.
    if (!forceRefresh && _fetchedThisSession) return;
    if (_isFetching) return;
    _isFetching = true;

    // Step 3: loader only when there is no cached content.
    final bool hasExistingData = _response != null;
    if (!hasExistingData) _status = ApiStatus.loading;

    _errorMessage = '';
    notifyListeners();

    // Step 4: fetch fresh data.
    try {
      final fresh = await _repository.getHitv();

      // Always keep the newest response (ads / qureka must be fresh).
      _response = fresh;

      // Replace the visible list on first load or on manual refresh.
      if (!hasExistingData || forceRefresh) {
        _hitvList = HitvFilter.unique(fresh.data?.hitv ?? []);
      }

      // Qureka now comes from this API (no Firebase).
      if (fresh.data?.qureka != null) {
        FirebaseAdConfig.instance.updateFromQureka(fresh.data!.qureka);
      }

      // Step 5: save for the next app open.
      try {
        await _saveCache(fresh);
      } catch (e) {
        debugPrint('Failed to save cache: $e');
      }

      _fetchedThisSession = true;
      _status = ApiStatus.success;
      _errorMessage = '';
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _status = hasExistingData ? ApiStatus.success : ApiStatus.error;
      FirebaseAdConfig.instance.markUnavailableIfNotReady();
    } catch (e) {
      _errorMessage = 'Something went wrong: $e';
      _status = hasExistingData ? ApiStatus.success : ApiStatus.error;
      FirebaseAdConfig.instance.markUnavailableIfNotReady();
    } finally {
      _isFetching = false;
    }

    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // CACHE
  // ---------------------------------------------------------------------------
  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<void> _saveCache(ModelDataModel data) async {
    final prefs = await _prefs;
    await prefs.setString(_cacheKey, jsonEncode(data.toJson()));
    await prefs.setInt(_lastFetchKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<ModelDataModel?> _readCache() async {
    final prefs = await _prefs;
    final cachedJson = prefs.getString(_cacheKey);
    if (cachedJson == null || cachedJson.isEmpty) return null;

    try {
      final decoded = jsonDecode(cachedJson);
      return ModelDataModel.fromJson(Map<String, dynamic>.from(decoded));
    } catch (e) {
      debugPrint('Cache parsing error: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // LISTS
  // ---------------------------------------------------------------------------
  List<Hitv> get hindiNovelList {
    return _hitvList.where((item) {
      final type = item.type?.trim().toLowerCase() ?? '';
      return type == 'movie';
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // SEARCH over the whole de-duplicated list
  // ---------------------------------------------------------------------------
  List<Hitv> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];

    final tokens = q.split(RegExp(r'\s+'));
    final results = <({int score, int index, Hitv item})>[];

    for (var i = 0; i < _hitvList.length; i++) {
      final item = _hitvList[i];
      final title = (item.title ?? '').toLowerCase();

      final haystack = [
        title,
        item.type ?? '',
        (item.year ?? '').toString(),
        ...item.genres,
        ...item.sections,
      ].join(' ').toLowerCase();

      if (!tokens.every(haystack.contains)) continue;

      final int score;
      if (title == q) {
        score = 0;
      } else if (title.startsWith(q)) {
        score = 1;
      } else if (title.contains(q)) {
        score = 2;
      } else {
        score = 3;
      }

      results.add((score: score, index: i, item: item));
    }

    results.sort((a, b) {
      final c = a.score.compareTo(b.score);
      return c != 0 ? c : a.index.compareTo(b.index);
    });

    return results.map((r) => r.item).toList();
  }
}