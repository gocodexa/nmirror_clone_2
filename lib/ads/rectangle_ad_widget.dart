import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_manager.dart';
import 'ad_shimmer.dart';

/// 300x250 medium rectangle ad using the "rectangle" ad unit from the
/// ads API. Shows [RectangleAdShimmer] while loading and collapses if
/// no ad could be loaded.
class RectangleAdWidget extends StatefulWidget {
  final EdgeInsetsGeometry padding;

  /// Always use the dark shimmer, instead of following the phone's
  /// light / dark mode.
  final bool forceDark;

  const RectangleAdWidget({
    super.key,
    this.padding = EdgeInsets.zero,
    this.forceDark = false,
  });

  @override
  State<RectangleAdWidget> createState() => _RectangleAdWidgetState();
}

class _RectangleAdWidgetState extends State<RectangleAdWidget> {
  AdWithView? _ad;
  bool _loaded = false;
  bool _failed = false;

  NativeAdColors? get _forcedColors =>
      widget.forceDark ? NativeAdColors.light : null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final String? adUnitId = (await AdManager.instance.config).rectangle;
    if (!mounted) return;

    if (adUnitId == null || adUnitId.trim().isEmpty) {
      setState(() => _failed = true);
      return;
    }

    final bool isGam = adUnitId.startsWith('/');
    if (isGam) {
      final AdManagerBannerAd ad = AdManagerBannerAd(
        adUnitId: adUnitId,
        sizes: [AdSize.mediumRectangle],
        request: const AdManagerAdRequest(),
        listener: AdManagerBannerAdListener(
          onAdLoaded: (_) {
            if (!mounted) return;
            setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            _ad = null;
            if (!mounted) return;
            setState(() => _failed = true);
          },
          onAdClicked: (_) => AdManager.instance.onAdClicked(),
        ),
      );
      _ad = ad;
      ad.load();
    } else {
      final BannerAd ad = BannerAd(
        adUnitId: adUnitId,
        size: AdSize.mediumRectangle,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (!mounted) return;
            setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            _ad = null;
            if (!mounted) return;
            setState(() => _failed = true);
          },
          onAdClicked: (_) => AdManager.instance.onAdClicked(),
        ),
      );
      _ad = ad;
      ad.load();
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed || !_loaded || _ad == null) return const SizedBox.shrink();

    return Padding(
      padding: widget.padding,
      child: Center(
        child: SizedBox(
          width: AdSize.mediumRectangle.width.toDouble(),
          height: AdSize.mediumRectangle.height.toDouble(),
          child: RepaintBoundary(child: AdWidget(ad: _ad!)),
        ),
      ),
    );
  }
}
