import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../repository/firebase_ad_config.dart';
import 'ad_config.dart';

void _log(Object message) {
  if (kDebugMode) {
    // ignore: avoid_print
    print('[AdManager] $message');
  }
}

/// Owns the app-wide full screen ads (App Open + Interstitial), the
/// ad unit ids from the API, and the "every 3 clicks" counter used on
/// the home screen.
class AdManager with WidgetsBindingObserver {
  AdManager._();

  static final AdManager instance = AdManager._();

  /// Number of home screen clicks between two interstitials.
  static const int clicksPerInterstitial = 3;

  /// Google drops app open ads after 4 hours.
  static const Duration _appOpenExpiry = Duration(hours: 4);

  final Completer<AdConfig> _config = Completer<AdConfig>();

  AdConfig? _resolvedConfig;
  AdConfig get currentConfig => _resolvedConfig ?? AdConfig.empty;

  /// Resolves once the ad unit ids have been fetched from the API.
  Future<AdConfig> get config => _config.future;

  bool _initStarted = false;

  AppOpenAd? _appOpenAd;
  DateTime? _appOpenLoadedAt;
  bool _loadingAppOpen = false;
  Future<void>? _appOpenLoad;

  AdManagerInterstitialAd? _interstitialAd;
  bool _loadingInterstitial = false;

  bool _isShowingFullScreenAd = false;

  /// Whether an interstitial ad is currently preloaded and ready to show.
  bool get isInterstitialReady => _interstitialAd != null;

  /// Whether any full-screen ad (app open, interstitial, or Qureka) is currently showing.
  bool get isShowingFullScreenAd => _isShowingFullScreenAd;

  /// Whether a rewarded interstitial ad is currently preloaded and ready to show.
  bool get isRewardedInterstitialReady => _rewardedInterstitialAd != null;

  // Set when the user taps an ad (it opens the browser / Play Store), so
  // coming back from it doesn't immediately throw an app open ad at them.
  bool _skipNextResume = false;

  // Off until the splash has finished, so the first resume of a cold
  // start doesn't show a second app open ad on top of the splash one.
  bool _resumeAdsEnabled = false;

  int _homeClicks = 0;

  StreamSubscription<AppState>? _appStateSub;

  /// Last lifecycle state seen by [didChangeAppLifecycleState].
  AppLifecycleState? _lastLifecycleState;

  // =========================================================
  // NATIVE AD CACHE
  //
  // Keyed by each placement's stable cacheKey (e.g. 'home_ad_1').
  // A NativeAdWidget that is disposed — a tab switch away from its
  // screen, or a pushed screen covering it — hands its already-loaded
  // ad here instead of throwing it away. The next time a widget for
  // that same placement mounts (tab switched back, screen popped) it
  // reuses the cached ad straight away: no new ad request, no shimmer.
  // =========================================================

  final Map<String, NativeAd> _nativeAdCache = {};

  /// Removes and returns the cached ad for [key], if any.
  NativeAd? takeCachedNativeAd(String key) => _nativeAdCache.remove(key);

  /// Stores [ad] for reuse under [key], disposing whatever was cached
  /// there before (shouldn't normally happen — defensive only).
  void cacheNativeAd(String key, NativeAd ad) {
    final NativeAd? previous = _nativeAdCache[key];
    if (previous != null && !identical(previous, ad)) {
      previous.dispose();
    }
    _nativeAdCache[key] = ad;
  }

  // =========================================================
  // INIT
  // =========================================================

  Future<void> init() async {
    if (_initStarted) {
      await config;
      return;
    }
    _initStarted = true;

    // Fetch the ad ids while the SDK initializes, not after — the SDK
    // init alone can take several seconds on a cold start.
    final Future<AdConfig> loading = AdConfig.load();
    await MobileAds.instance.initialize();
    final AdConfig loaded = await loading;
    _resolvedConfig = loaded;
    if (!_config.isCompleted) {
      _config.complete(loaded);
    }

    _loadAppOpen();
    loadInterstitial();
    loadRewardedInterstitial();
    FirebaseAdConfig.instance.prefetch();

    AppStateEventNotifier.startListening();
    _appStateSub = AppStateEventNotifier.appStateStream.listen((state) {
      if (state == AppState.foreground) _onAppResumed();
    });

    // AppStateEventNotifier only fires for a full background/foreground
    // cycle (home button, app switcher). Pulling down the notification
    // shade or Control Center, or opening the system Recents screen,
    // only ever takes the app through "inactive" — never a full
    // background — so that alone misses it. This observer catches the
    // "inactive -> resumed" transition those produce too, so an app
    // open ad shows after closing them as well. (A genuine full
    // background/foreground cycle passes through "inactive" right
    // before "resumed" too, so this also re-fires there — harmless,
    // _showAppOpen()/_loadAppOpen() are already no-ops when there's
    // nothing new to do.)
    WidgetsBinding.instance.addObserver(this);
  }

  void dispose() {
    _appStateSub?.cancel();
    AppStateEventNotifier.stopListening();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final AppLifecycleState? previous = _lastLifecycleState;
    _lastLifecycleState = state;

    if (state == AppLifecycleState.resumed &&
        previous == AppLifecycleState.inactive) {
      _onAppResumed();
    }
  }

  /// Native / banner widgets call this when their ad is tapped.
  void onAdClicked() {
    _skipNextResume = true;
  }

  /// Call this immediately before launching an external Activity (e.g. the
  /// system package installer, a file-manager Intent, or the launcher-picker
  /// dialog) so that the App Open Ad does NOT fire when the user returns to
  /// Zuppe. Safe to call multiple times; the flag is consumed on the next
  /// resume.
  void suppressNextResume() {
    _skipNextResume = true;
  }

  // =========================================================
  // APP OPEN
  // =========================================================

  bool get _appOpenAvailable =>
      _appOpenAd != null &&
      _appOpenLoadedAt != null &&
      DateTime.now().difference(_appOpenLoadedAt!) < _appOpenExpiry;

  /// Returns the in-flight load if there is one, so the splash can wait
  /// for the load that [init] already started.
  Future<void> _loadAppOpen() {
    if (_appOpenAvailable) return Future<void>.value();
    if (_loadingAppOpen) return _appOpenLoad ?? Future<void>.value();
    _loadingAppOpen = true;

    final Completer<void> done = Completer<void>();
    _appOpenLoad = done.future;
    _requestAppOpen(done);
    return done.future;
  }

  Future<void> _requestAppOpen(Completer<void> done) async {
    final String? adUnitId = (await config).appOpen;

    if (adUnitId == null) {
      _loadingAppOpen = false;
      if (!done.isCompleted) done.complete();
      return;
    }

    await AppOpenAd.loadWithAdManagerAdRequest(
      adUnitId: adUnitId,
      adManagerAdRequest: const AdManagerAdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd?.dispose();
          _appOpenAd = ad;
          _appOpenLoadedAt = DateTime.now();
          _loadingAppOpen = false;
          if (!done.isCompleted) done.complete();
        },
        onAdFailedToLoad: (error) {
          _log('App open failed to load: $error');
          _loadingAppOpen = false;
          if (!done.isCompleted) done.complete();
        },
      ),
    );
  }

  /// Shows an app open ad if one is ready. [onDone] always runs exactly
  /// once — after the ad is dismissed, or right away if nothing showed.
  void _showAppOpen({VoidCallback? onDone}) {
    final AppOpenAd? ad = _appOpenAd;

    if (_isShowingFullScreenAd || ad == null || !_appOpenAvailable) {
      if (ad != null && !_appOpenAvailable) {
        ad.dispose();
        _appOpenAd = null;
      }
      _loadAppOpen();
      onDone?.call();
      return;
    }

    _appOpenAd = null;
    _isShowingFullScreenAd = true;

    void finish() {
      _isShowingFullScreenAd = false;
      // The ad Activity closing also resumes the host Activity, which
      // fires didChangeAppLifecycleState's inactive->resumed path and
      // would otherwise show a second app open ad right on top of
      // this one. Swallow that one resume.
      _skipNextResume = true;
      _loadAppOpen();
      onDone?.call();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdClicked: (_) => _skipNextResume = true,
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _log('App open failed to show: $error');
        ad.dispose();
        finish();
      },
    );

    ad.show();
  }

  /// Splash: wait (up to [timeout]) for an app open ad, show it, then
  /// run [onDone]. Resume ads will only activate once onboarding completes.
  Future<void> showSplashAppOpen({
    required VoidCallback onDone,
    Duration timeout = const Duration(seconds: 7),
  }) async {
    try {
      await init().timeout(timeout);
      await _loadAppOpen().timeout(timeout);
    } catch (_) {
      // Timed out — carry on without the ad.
    }

    _showAppOpen(onDone: onDone);
  }

  /// Turn on resume ads when user has entered the main app (e.g. HomeScreen).
  void enableResumeAds() {
    _resumeAdsEnabled = true;
  }

  void _onAppResumed() {
    if (!_resumeAdsEnabled) return;

    if (_skipNextResume) {
      _skipNextResume = false;
      return;
    }

    _showAppOpen();
  }

  // =========================================================
  // INTERSTITIAL
  // =========================================================

  Future<void> loadInterstitial() => _loadInterstitial();

  Future<void> _loadInterstitial() async {
    if (_loadingInterstitial || _interstitialAd != null) return;
    _loadingInterstitial = true;

    final String? adUnitId = (await config).interstitial;

    if (adUnitId == null) {
      _loadingInterstitial = false;
      return;
    }

    await AdManagerInterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdManagerAdRequest(),
      adLoadCallback: AdManagerInterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _loadingInterstitial = false;
        },
        onAdFailedToLoad: (error) {
          _log('Interstitial failed to load: $error');
          _loadingInterstitial = false;
        },
      ),
    );
  }

  /// Shows an interstitial if one is ready, then runs [onDone] after it
  /// is closed. If none is ready, [onDone] runs immediately (or falls back
  /// to Qureka tabs if [fallbackToQureka] is true).
  void showInterstitial(
    VoidCallback onDone, {
    VoidCallback? onWillShow,
    bool fallbackToQureka = true,
  }) {
    final AdManagerInterstitialAd? ad = _interstitialAd;

    if (ad == null || _isShowingFullScreenAd) {
      _loadInterstitial();
      if (fallbackToQureka) {
        FirebaseAdConfig.instance.showAsAd(
          onDone: onDone,
          onWillShow: onWillShow,
        );
      } else {
        onDone();
      }
      return;
    }

    _interstitialAd = null;
    _isShowingFullScreenAd = true;

    void finish() {
      _isShowingFullScreenAd = false;
      _skipNextResume = true;
      _loadInterstitial();
      onDone();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdClicked: (_) => _skipNextResume = true,
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _log('Interstitial failed to show: $error');
        ad.dispose();
        finish();
      },
    );

    onWillShow?.call();
    ad.show();
  }

  int _tabChangeClicks = 0;

  /// Tracks tab changes (e.g. bottom navigation).
  /// Every 3rd click shows an interstitial ad.
  void onTabChanged({VoidCallback? onDone}) {
    _tabChangeClicks++;
    _log('Tab change count: $_tabChangeClicks / 3');

    if (_tabChangeClicks >= 3) {
      _tabChangeClicks = 0;
      showInterstitial(onDone ?? () {});
      return;
    }

    if (_interstitialAd == null) {
      loadInterstitial();
    }
    onDone?.call();
  }

  int _shortsScrollCount = 0;

  /// Tracks a scroll in Shorts / Reels.
  /// Every 5th scroll shows an interstitial ad.
  void onShortsScrolled({VoidCallback? onDone, VoidCallback? onWillShow}) {
    _shortsScrollCount++;
    _log('Shorts scroll count: $_shortsScrollCount / 5');

    if (_shortsScrollCount >= 5) {
      _shortsScrollCount = 0;
      showInterstitial(onDone ?? () {}, onWillShow: onWillShow);
      return;
    }

    if (_interstitialAd == null) {
      loadInterstitial();
    }
    onDone?.call();
  }

  /// Shows Qureka fallback ad in the browser.
  /// Used on onboarding steps, profile steps, and video clicks.
  void showQureka({
    required VoidCallback onDone,
    VoidCallback? onWillShow,
    bool force = false,
  }) {
    showQurekaTabs(onDone: onDone, onWillShow: onWillShow, force: force);
  }

  /// Opens 3 Qureka tabs in Chrome's native stack on button click (Next, Continue,
  /// Get Started) or video click.
  /// Tab 1, Tab 2, Tab 3 are loaded into Chrome.
  /// Top is Tab 3 -> Back reveals Tab 2 -> Back reveals Tab 1 -> Back returns to App.
  void showQurekaTabs({
    required VoidCallback onDone,
    VoidCallback? onWillShow,
    bool force = false,
  }) {
    if (FirebaseAdConfig.instance.isFetched &&
        !FirebaseAdConfig.instance.isEnabled &&
        !force) {
      debugPrint('AdManager: Qureka is disabled in Firebase RTDB (enabled=false)');
      onDone();
      return;
    }
    FirebaseAdConfig.instance.showAsAd(
      onDone: onDone,
      onWillShow: onWillShow,
      force: force,
    );
  }

  /// Home screen clicks (games + bottom navigation): every
  /// [clicksPerInterstitial]th click shows an interstitial before
  /// [action] runs.
  void onHomeClick(VoidCallback action) {
    _homeClicks++;

    if (_homeClicks >= clicksPerInterstitial && _interstitialAd != null) {
      _homeClicks = 0;
      showInterstitial(action);
      return;
    }

    if (_interstitialAd == null) _loadInterstitial();
    action();
  }

  // =========================================================
  // REWARDED INTERSTITIAL
  // =========================================================

  RewardedInterstitialAd? _rewardedInterstitialAd;
  bool _loadingRewardedInterstitial = false;

  Future<void> loadRewardedInterstitial() async {
    if (_loadingRewardedInterstitial || _rewardedInterstitialAd != null) return;
    _loadingRewardedInterstitial = true;

    final String? configuredId = (await config).rewardedInterstitial;
    final String? adUnitId = configuredId;

    if (adUnitId == null || adUnitId.trim().isEmpty) {
      _loadingRewardedInterstitial = false;
      _log('Rewarded interstitial: no AdX ID — Firebase/Qureka will be used as fallback');
      FirebaseAdConfig.instance.prefetch();
      return;
    }

    final callback = RewardedInterstitialAdLoadCallback(
      onAdLoaded: (ad) {
        _rewardedInterstitialAd = ad;
        _loadingRewardedInterstitial = false;
        _log('Rewarded interstitial loaded: $adUnitId');
      },
      onAdFailedToLoad: (error) {
        _log('Rewarded interstitial failed to load (AdX): $error — Firebase/Qureka fallback ready');
        _loadingRewardedInterstitial = false;
        FirebaseAdConfig.instance.prefetch();
      },
    );

    final bool isGam = adUnitId.startsWith('/');
    try {
      if (isGam) {
        await RewardedInterstitialAd.loadWithAdManagerAdRequest(
          adUnitId: adUnitId,
          rewardedInterstitialAdLoadCallback: callback,
          adManagerRequest: const AdManagerAdRequest(),
        );
      } else {
        await RewardedInterstitialAd.load(
          adUnitId: adUnitId,
          request: const AdRequest(),
          rewardedInterstitialAdLoadCallback: callback,
        );
      }
    } catch (e) {
      _log('Rewarded interstitial load error: $e');
      _loadingRewardedInterstitial = false;
      FirebaseAdConfig.instance.prefetch();
    }
  }

  /// Shows a rewarded interstitial using the priority chain:
  ///   1. AdX loaded → show it, call [onDone] after dismissed.
  ///   2. AdX not loaded → show Firebase/Qureka URL in browser, call [onDone].
  ///   3. Neither available → call [onDone] immediately (app works normally).
  void showRewardedInterstitial(
    VoidCallback onDone, {
    VoidCallback? onWillShow,
    OnUserEarnedRewardCallback? onUserEarnedReward,
  }) {
    final RewardedInterstitialAd? ad = _rewardedInterstitialAd;

    // ── 1. AdX ad is ready → show it ──────────────────────────────────────
    if (ad != null && !_isShowingFullScreenAd) {
      _rewardedInterstitialAd = null;
      _isShowingFullScreenAd = true;

      void finish() {
        _isShowingFullScreenAd = false;
        _skipNextResume = true;
        loadRewardedInterstitial();
        onDone();
      }

      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdClicked: (_) => _skipNextResume = true,
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          finish();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          _log('Rewarded interstitial failed to show: $error — trying Firebase/Qureka fallback');
          ad.dispose();
          _isShowingFullScreenAd = false;
          _showFirebaseFallback(onDone: onDone, onWillShow: onWillShow);
        },
      );

      try {
        onWillShow?.call();
        ad.show(
          onUserEarnedReward:
              onUserEarnedReward ??
              (AdWithoutView ad, RewardItem reward) {
                _log('User earned reward: ${reward.amount} ${reward.type}');
              },
        );
      } catch (e) {
        _log('Rewarded interstitial show error: $e — trying Firebase/Qureka fallback');
        ad.dispose();
        _isShowingFullScreenAd = false;
        _showFirebaseFallback(onDone: onDone, onWillShow: onWillShow);
      }
      return;
    }

    // ── 2. AdX not loaded → try Firebase/Qureka ───────────────────────────
    _log('Rewarded interstitial: AdX not loaded — trying Firebase/Qureka fallback');
    loadRewardedInterstitial();
    _showFirebaseFallback(onDone: onDone, onWillShow: onWillShow);
  }

  void _showFirebaseFallback({
    required VoidCallback onDone,
    VoidCallback? onWillShow,
  }) {
    if (_isShowingFullScreenAd) {
      onDone();
      return;
    }
    _isShowingFullScreenAd = true;

    FirebaseAdConfig.instance.showAsAd(
      onDone: () {
        _isShowingFullScreenAd = false;
        onDone();
      },
      onWillShow: onWillShow,
    );
  }
}
