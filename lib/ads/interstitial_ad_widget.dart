import 'package:flutter/foundation.dart';
import 'ad_manager.dart';

/// Manages full-screen interstitial ads across the app.
/// Delegates to [AdManager.instance] to ensure ad lifecycle coordination,
/// resume suppression (preventing conflicting AppOpen ads), and consistent state.
class InterstitialAdManager {
  InterstitialAdManager._();

  /// Whether an interstitial ad is loaded and ready to be shown.
  static bool get isReady => AdManager.instance.isInterstitialReady;

  /// Whether a full-screen ad is currently active on screen.
  static bool get isShowingAd => AdManager.instance.isShowingFullScreenAd;

  /// Preloads an interstitial ad if not already loaded or loading.
  static void loadAd() {
    AdManager.instance.loadInterstitial();
  }

  /// Shows the interstitial ad if ready.
  /// [onAdClosed] is ALWAYS called:
  /// - after the ad is dismissed by the user, OR
  /// - immediately if no ad was loaded, OR
  /// - if the ad fails to show.
  /// [onAdWillShow] is called right before the ad appears on screen.
  static void showAd({
    required VoidCallback onAdClosed,
    VoidCallback? onAdWillShow,
  }) {
    AdManager.instance.showInterstitial(onAdClosed, onWillShow: onAdWillShow);
  }

  /// Shows Qureka fallback ad (used on onboarding/profile steps and video clicks).
  static void showQureka({
    required VoidCallback onDone,
    VoidCallback? onWillShow,
  }) {
    AdManager.instance.showQureka(onDone: onDone, onWillShow: onWillShow);
  }

  /// Records a tab change (bottom navigation bar or TabBar).
  /// Every 3rd tab change triggers an interstitial ad.
  static void onTabChanged({VoidCallback? onDone}) {
    AdManager.instance.onTabChanged(onDone: onDone);
  }

  /// Records a short/reel scroll.
  /// Every 5th scroll triggers an interstitial ad.
  static void onShortsScrolled({
    VoidCallback? onDone,
    VoidCallback? onWillShow,
  }) {
    AdManager.instance.onShortsScrolled(
      onDone: onDone,
      onWillShow: onWillShow,
    );
  }
}

/// Convenience alias if referenced as InterstitialAdWidget.
typedef InterstitialAdWidget = InterstitialAdManager;
