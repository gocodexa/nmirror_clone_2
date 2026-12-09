import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ads/ad_manager.dart';
import '../models/model_movie.dart'; // contains Qureka

/// Qureka ad, 100% driven by the API (`data.qureka`):
///   - qureka.enabled   -> turns Qureka on / off
///   - qureka.qurekaUrl -> the URL to open (nothing is hardcoded)
///
/// The URL field can hold ONE url or several separated by comma, space or
/// new line, e.g. "https://a.com, https://b.com, https://c.com".
///   1 url  -> 3 tabs are built from it (?tab=2, ?tab=3)
///   2+ urls -> those urls are opened as they are (max [maxTabs])
///
/// Every call of [updateFromQureka] replaces the old values, so a change
/// made in the admin panel is used after the next API load.
class FirebaseAdConfig extends ChangeNotifier {
  FirebaseAdConfig._();
  static final FirebaseAdConfig instance = FirebaseAdConfig._();

  static const MethodChannel _chromeTabsChannel =
  MethodChannel('zuppe/chrome_tabs');

  /// Maximum number of tabs opened at once.
  static const int maxTabs = 3;

  /// How long showAsAd / getTabUrls wait for the API on a cold start.
  static const Duration _waitTimeout = Duration(seconds: 4);

  bool _enabled = false;
  bool _ready = false;
  List<String> _urls = const [];
  Completer<void> _readyCompleter = Completer<void>();

  // ---------------------------------------------------------------------------
  // CONFIG INPUT (called from AdConfig and HitvProvider)
  // ---------------------------------------------------------------------------
  void updateFromQureka(Qureka? qureka) {
    final bool enabled = qureka?.enabled == true;
    final List<String> urls = _parseUrls(qureka?.qurekaUrl);

    final bool newEnabled = enabled && urls.isNotEmpty;

    if (enabled && urls.isEmpty) {
      debugPrint(
          'FirebaseAdConfig: qureka.enabled = true but qurekaUrl is empty/invalid -> disabled');
    }

    final bool changed = newEnabled != _enabled || !listEquals(urls, _urls);

    _enabled = newEnabled;
    _urls = newEnabled ? urls : const [];

    debugPrint(newEnabled
        ? 'FirebaseAdConfig: Qureka ENABLED (from API) — urls=$_urls'
        : 'FirebaseAdConfig: Qureka DISABLED (from API)');

    _markReady();
    if (changed) notifyListeners();
  }

  /// API failed and there is no data: stop waiting, Qureka stays off.
  void markUnavailableIfNotReady() {
    if (_ready) return;
    _enabled = false;
    _urls = const [];
    _markReady();
    notifyListeners();
  }

  /// Forget everything (for example before a forced refresh).
  void reset() {
    _enabled = false;
    _urls = const [];
    _ready = false;
    if (_readyCompleter.isCompleted) _readyCompleter = Completer<void>();
    notifyListeners();
  }

  void _markReady() {
    _ready = true;
    if (!_readyCompleter.isCompleted) _readyCompleter.complete();
  }

  Future<void> _waitUntilReady() async {
    if (_ready) return;
    try {
      await _readyCompleter.future.timeout(_waitTimeout);
    } catch (_) {}
  }

  /// Kept so old callers still compile. Nothing to prefetch anymore.
  void prefetch() {}

  bool get isEnabled => _enabled;
  bool get isFetched => _ready;

  // ---------------------------------------------------------------------------
  // URL HELPERS
  // ---------------------------------------------------------------------------
  static List<String> _parseUrls(String? raw) {
    if (raw == null) return const [];
    final result = <String>[];

    for (final part in raw.split(RegExp(r'[,\s;|]+'))) {
      var u = part.trim();
      if (u.isEmpty || u.toLowerCase() == 'null') continue;
      if (!u.startsWith('http')) u = 'https://$u';

      final uri = Uri.tryParse(u);
      if (uri == null || uri.host.isEmpty) continue;

      if (!result.contains(u)) result.add(u);
      if (result.length >= maxTabs) break;
    }
    return result;
  }

  static String _buildTabUrl(String baseUrl, int tabIndex) {
    try {
      final uri = Uri.parse(baseUrl);
      final params = Map<String, String>.from(uri.queryParameters);
      params['tab'] = tabIndex.toString();
      return uri.replace(queryParameters: params).toString();
    } catch (_) {
      final sep = baseUrl.contains('?') ? '&' : '?';
      return '$baseUrl${sep}tab=$tabIndex';
    }
  }

  Future<String?> getAccessUrl() async {
    await _waitUntilReady();
    if (!_enabled || _urls.isEmpty) return null;
    return _urls.first;
  }

  /// Tabs to open. Empty list when Qureka is disabled in the API.
  Future<List<String>> getTabUrls() async {
    await _waitUntilReady();

    if (!_enabled || _urls.isEmpty) {
      debugPrint('FirebaseAdConfig: getTabUrls — Qureka disabled in API. 0 tabs.');
      return [];
    }

    // Several urls in the API -> use them as they are
    if (_urls.length > 1) return List<String>.from(_urls);

    // One url -> build the extra tabs from it
    final base = _urls.first;
    return [
      base,
      for (var i = 2; i <= maxTabs; i++) _buildTabUrl(base, i),
    ];
  }

  // ---------------------------------------------------------------------------
  // OPEN
  // ---------------------------------------------------------------------------
  Future<void> _openTabs(List<String> urls) async {
    try {
      AdManager.instance.suppressNextResume();
      final bool? ok =
      await _chromeTabsChannel.invokeMethod<bool>('openThreeTabs', {
        'url': urls.isNotEmpty ? urls[0] : null,
        'url1': urls.isNotEmpty ? urls[0] : null,
        'url2': urls.length > 1 ? urls[1] : null,
        'url3': urls.length > 2 ? urls[2] : null,
      });
      if (ok == true) {
        debugPrint('FirebaseAdConfig: ${urls.length} Chrome tabs launched');
        return;
      }
    } catch (e) {
      debugPrint('FirebaseAdConfig: native channel failed: $e -> external browser');
    }

    // Fallback: normal external launch
    for (int i = 0; i < urls.length; i++) {
      try {
        await launchUrl(Uri.parse(urls[i]),
            mode: LaunchMode.externalApplication);
      } catch (e) {
        debugPrint('FirebaseAdConfig: fallback launch tab ${i + 1} error: $e');
      }
      if (i < urls.length - 1) {
        await Future.delayed(const Duration(milliseconds: 250));
      }
    }
  }

  Future<void> showAsAd({
    required VoidCallback onDone,
    VoidCallback? onWillShow,
    bool force = false,
  }) async {
    bool doneCalled = false;
    void callDone() {
      if (!doneCalled) {
        doneCalled = true;
        onDone();
      }
    }

    await _waitUntilReady();

    if (!_enabled) {
      debugPrint('FirebaseAdConfig: showAsAd — Qureka DISABLED in API. Skipping.');
      callDone();
      return;
    }

    try {
      final urls = await getTabUrls();
      if (urls.isEmpty) {
        callDone();
        return;
      }

      debugPrint('FirebaseAdConfig: opening Qureka urls: $urls');
      onWillShow?.call();
      await _openTabs(urls);
    } catch (e) {
      debugPrint('FirebaseAdConfig: showAsAd error: $e');
    }

    callDone();
  }
}