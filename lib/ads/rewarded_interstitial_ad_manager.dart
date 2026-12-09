import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_manager.dart';

/// Manages full-screen rewarded interstitial ads across the app.
/// Delegates to [AdManager.instance] to ensure ad lifecycle coordination,
/// resume suppression (preventing conflicting AppOpen ads), and consistent state.
class RewardedInterstitialAdManager {
  RewardedInterstitialAdManager._();

  /// Whether a rewarded interstitial ad is loaded and ready to be shown.
  static bool get isReady => AdManager.instance.isRewardedInterstitialReady;

  /// Whether a full-screen ad is currently active on screen.
  static bool get isShowingAd => AdManager.instance.isShowingFullScreenAd;

  /// Preloads a rewarded interstitial ad if not already loaded or loading.
  static void loadAd() {
    AdManager.instance.loadRewardedInterstitial();
  }

  /// Shows the rewarded interstitial ad if ready.
  /// [onAdClosed] is ALWAYS called:
  /// - after the ad is dismissed by the user, OR
  /// - immediately if no ad was loaded, OR
  /// - if the ad fails to show.
  /// [onAdWillShow] is called right before the ad appears on screen.
  static void showAd({
    required VoidCallback onAdClosed,
    VoidCallback? onAdWillShow,
    OnUserEarnedRewardCallback? onUserEarnedReward,
  }) {
    AdManager.instance.showRewardedInterstitial(
      onAdClosed,
      onWillShow: onAdWillShow,
      onUserEarnedReward: onUserEarnedReward,
    );
  }
}
