import 'package:flutter/foundation.dart';
import '../models/reel_model.dart';
import '../repository/reels_repository.dart';

enum ReelsStatus { initial, loading, success, error }

class ReelsProvider extends ChangeNotifier {
  ReelsStatus _status = ReelsStatus.initial;
  List<ReelModel> _reels = [];
  String _errorMessage = '';
  bool _isFetching = false;
  bool _initialized = false;

  ReelsStatus get status => _status;
  List<ReelModel> get reels => _reels;
  String get errorMessage => _errorMessage;
  bool get isFetching => _isFetching;

  ReelsProvider() {
    // Automatically initialize at app launch (called when Provider creates it in main.dart)
    initAtAppStart();
  }

  /// App Startup Initialization:
  /// - Checks if cached reels exist.
  /// - If cache exists (app restart): loads cached reels immediately into memory.
  ///   Zero loading time when switching to Shorts tab, and NO API CALL on restart!
  /// - If cache is empty (first time opening the app): calls reels API immediately
  ///   and stores results in cache.
  Future<void> initAtAppStart() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final cached = await ReelsApiServices.loadCache();
      if (cached != null && cached.isNotEmpty) {
        final parsed = _parseRaw(cached);
        if (parsed.isNotEmpty) {
          _reels = parsed;
          _status = ReelsStatus.success;
          _errorMessage = '';
          notifyListeners();
          debugPrint(
            '⚡ [Reels] Loaded ${_reels.length} cached reels at app startup. '
            'Zero loading time. API NOT called on app restart.',
          );
          return;
        }
      }

      // First time app open: cache is empty, call API immediately!
      debugPrint('🚀 [Reels] First time app open detected: calling reels API immediately...');
      await _fetchAndCache(isFirstTime: true);
    } catch (e) {
      debugPrint('⚠️ [Reels] Error during initAtAppStart: $e');
      if (_reels.isEmpty) {
        _useFallback();
      }
    }
  }

  /// User pull-to-refresh in Shorts screen:
  /// Calls API again and updates the local cache with fresh data.
  Future<void> refresh() async {
    if (_isFetching) return;
    debugPrint('🔄 [Reels] User refreshed shorts screen: calling API and updating cache...');
    await _fetchAndCache(isFirstTime: false);
  }

  /// Internal fetch & cache worker
  Future<void> _fetchAndCache({required bool isFirstTime}) async {
    if (_isFetching) return;
    _isFetching = true;

    // Show loading indicator only when we have no reels yet (e.g. first app open)
    if (_reels.isEmpty) {
      _status = ReelsStatus.loading;
      _errorMessage = '';
      notifyListeners();
    }

    try {
      final raw = await ReelsApiServices.fetchFresh();
      final fresh = _parseRaw(raw);

      if (fresh.isNotEmpty) {
        _reels = fresh;
        _status = ReelsStatus.success;
        _errorMessage = '';
        debugPrint('✅ [Reels] Successfully fetched and cached ${_reels.length} reels');
      } else if (_reels.isEmpty) {
        _useFallback();
      }
    } catch (e) {
      debugPrint('⚠️ [Reels] API fetch error: $e');
      // If we already have reels in memory, preserve them so user isn't disrupted
      if (_reels.isEmpty) {
        _useFallback(errorMsg: 'Could not load reels: $e');
      }
    } finally {
      _isFetching = false;
      notifyListeners();
    }
  }

  void _useFallback({String? errorMsg}) {
    final fallback = _parseRaw(ReelsApiServices.staticFallbackReels);
    if (fallback.isNotEmpty) {
      _reels = fallback;
      _status = ReelsStatus.success;
      _errorMessage = '';
      debugPrint('ℹ️ [Reels] Using static fallback reels');
    } else {
      _status = ReelsStatus.error;
      _errorMessage = errorMsg ?? 'No reels available';
    }
  }

  List<ReelModel> _parseRaw(List<dynamic> raw) {
    final list = raw
        .whereType<Map>()
        .map((m) => ReelModel.fromMap(m))
        .where((r) => r.hasVideo)
        .toList();
    list.shuffle();
    return list;
  }
}
