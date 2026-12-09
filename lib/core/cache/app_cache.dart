class AppCache {
  AppCache._();
  static final AppCache instance = AppCache._();

  final Map<String, dynamic> _store = {};

  /// true on cold start and after resume from background.
  /// Each cache key is refreshed from the API once, then flag is cleared for that key.
  final Set<String> _refreshedThisSession = {};

  T? get<T>(String key) => _store[key] as T?;

  void set(String key, dynamic value) {
    _store[key] = value;
    _refreshedThisSession.add(key);
  }

  bool needsRefresh(String key) =>
      !_refreshedThisSession.contains(key) || !_store.containsKey(key);

  /// Call on app open / resume: next read of every key will hit the API.
  void markAllStale() => _refreshedThisSession.clear();

  void clear() {
    _store.clear();
    _refreshedThisSession.clear();
  }
}