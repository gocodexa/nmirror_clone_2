import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'ad_manager.dart';
import 'ad_shimmer.dart';

/// Standard 320x50 banner. Shows [BannerAdShimmer] while loading and
/// collapses if no ad could be loaded or the phone is offline.
///
/// [onShownChanged] reports whether a banner is actually on screen right
/// now (loaded, online, and its page not covered by another screen).
class BannerAdWidget extends StatefulWidget {
  final ValueChanged<bool>? onShownChanged;

  const BannerAdWidget({super.key, this.onShownChanged});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  AdWithView? _ad;
  bool _loading = false;
  bool _loaded = false;
  bool _failed = false;

  bool _online = true;
  bool _pageVisible = true;
  bool? _reportedShown;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  bool get _shown => _online && _loaded && _ad != null && _pageVisible;

  @override
  void initState() {
    super.initState();
    _watchConnectivity();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Off while another screen (a game etc.) is pushed on top.
    final bool visible = TickerMode.valuesOf(context).enabled;
    if (visible != _pageVisible) {
      _pageVisible = visible;
      _reportShown();
    }
  }

  static bool _isOnline(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  Future<void> _watchConnectivity() async {
    _connectivitySub = Connectivity().onConnectivityChanged.listen(
      (results) => _setOnline(_isOnline(results)),
    );

    try {
      _setOnline(_isOnline(await Connectivity().checkConnectivity()));
    } catch (_) {
      _setOnline(true);
    }
  }

  void _setOnline(bool online) {
    if (!mounted) return;

    final bool changed = online != _online;
    if (changed) setState(() => _online = online);

    // (Re)load when we're online and have no ad — first start, or the
    // connection came back after a failed load.
    if (online && !_loaded && !_loading) {
      if (_failed) setState(() => _failed = false);
      _load();
    }

    _reportShown();
  }

  // =========================================================
  // LOAD
  // =========================================================

  Future<void> _load({bool useRectangleId = false}) async {
    _loading = true;

    final AdConfig ids = await AdManager.instance.config;
    if (!mounted) return;

    final String? adUnitId = useRectangleId ? ids.rectangle : ids.banner;

    if (adUnitId == null || adUnitId.trim().isEmpty) {
      if (!useRectangleId &&
          ids.rectangle != null &&
          ids.rectangle!.trim().isNotEmpty) {
        _load(useRectangleId: true);
      } else {
        _onFailed();
      }
      return;
    }

    final bool isGam = adUnitId.startsWith('/');
    if (isGam) {
      final AdManagerBannerAd ad = AdManagerBannerAd(
        adUnitId: adUnitId,
        sizes: [AdSize.banner],
        request: const AdManagerAdRequest(),
        listener: AdManagerBannerAdListener(
          onAdLoaded: (_) {
            _loading = false;
            if (!mounted) return;
            setState(() => _loaded = true);
            _reportShown();
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            _ad = null;
            if (!mounted) return;

            if (!useRectangleId &&
                ids.rectangle != null &&
                ids.rectangle!.trim().isNotEmpty &&
                ids.rectangle != ids.banner) {
              _load(useRectangleId: true);
              return;
            }

            _onFailed();
          },
          onAdClicked: (_) => AdManager.instance.onAdClicked(),
        ),
      );
      _ad = ad;
      ad.load();
    } else {
      final BannerAd ad = BannerAd(
        adUnitId: adUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            _loading = false;
            if (!mounted) return;
            setState(() => _loaded = true);
            _reportShown();
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            _ad = null;
            if (!mounted) return;

            if (!useRectangleId &&
                ids.rectangle != null &&
                ids.rectangle!.trim().isNotEmpty &&
                ids.rectangle != ids.banner) {
              _load(useRectangleId: true);
              return;
            }

            _onFailed();
          },
          onAdClicked: (_) => AdManager.instance.onAdClicked(),
        ),
      );
      _ad = ad;
      ad.load();
    }
  }

  void _onFailed() {
    _loading = false;
    if (!mounted) return;
    setState(() => _failed = true);
    _reportShown();
  }

  // =========================================================
  // REPORT
  // =========================================================

  void _reportShown() {
    final bool shown = _shown;
    if (shown == _reportedShown) return;
    _reportedShown = shown;

    final ValueChanged<bool>? callback = widget.onShownChanged;
    if (callback == null) return;

    // Not during build/layout of this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => callback(shown));
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  // =========================================================
  // UI
  // =========================================================

  @override
  Widget build(BuildContext context) {
    if (_failed || !_online) return const SizedBox.shrink();

    if (!_loaded || _ad == null) {
      return const SizedBox.shrink();
    }

    return Container(
      height: BannerAdShimmer.height,
      width: double.infinity,
      color: Colors.white,
      alignment: Alignment.center,
      child: SizedBox(
        width: AdSize.banner.width.toDouble(),
        height: AdSize.banner.height.toDouble(),
        child: RepaintBoundary(child: AdWidget(ad: _ad!)),
      ),
    );
  }
}
