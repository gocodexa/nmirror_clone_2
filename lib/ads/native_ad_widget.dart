import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'ad_manager.dart';
import 'ad_shimmer.dart';

/// Native ad rendered by the Android "zuppeNative" / "zuppeNativeDark"
/// factories. Shows [NativeAdShimmer] while loading and collapses if no
/// ad could be loaded.
///
/// CHANGES in this version (why ads were silently missing):
///  * If the ad config has no unit id yet (config still loading on the
///    very first screens), it now RETRIES instead of failing forever.
///  * If the VIDEO unit (config.nativeVideo) fails to load after its
///    retries, it automatically FALLS BACK to the standard native unit
///    (config.native) — and the other way round.
///  * Every step logs with the "[NativeAd]" tag so you can see the real
///    reason in logcat / the debug console.
class NativeAdWidget extends StatefulWidget {
  final EdgeInsetsGeometry padding;

  /// Always use the dark layout (Studio / home screens).
  final bool forceDark;

  /// Stable identity for this placement (e.g. 'home_ad_1').
  final String? cacheKey;

  /// Whether to prefer the native video ad unit if configured.
  final bool isVideo;

  const NativeAdWidget({
    super.key,
    this.padding = EdgeInsets.zero,
    this.forceDark = false,
    this.cacheKey,
    this.isVideo = false,
  });

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => _active;

  static const int _maxRetries = 2;

  /// How many times to wait for the ad config to contain a unit id.
  static const int _maxConfigRetries = 5;

  static const double _activateScreens = 0.75;
  static const double _visibleScreens = 0.2;

  static const MethodChannel _channel = MethodChannel('zuppe/native_ads');
  static int _nextSlotId = 0;

  final String _slotId = 'slot${_nextSlotId++}';

  NativeAd? _ad;

  bool _active = false;
  bool _loaded = false;
  bool _failed = false;
  int _attempt = 0;
  int _configAttempt = 0;

  /// true once the preferred unit failed and we switched to the other one.
  bool _useAlternateUnit = false;

  bool _routeReady = false;
  bool _pageVisible = true;
  bool _near = false;
  Brightness? _brightness;
  bool _settled = false;
  bool? _nativePaused;

  ScrollPosition? _scrollPosition;
  bool _checkScheduled = false;

  NativeAdColors? get _forcedColors =>
      widget.forceDark ? NativeAdColors.dark : null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _waitForRoute());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final Brightness brightness = MediaQuery.platformBrightnessOf(context);
    final Brightness? previous = _brightness;
    _brightness = brightness;
    if (!widget.forceDark &&
        previous != null &&
        previous != brightness &&
        _ad != null) {
      _ad?.dispose();
      _ad = null;
      _loaded = false;
      _nativePaused = null;
      _attempt = 0;
      _load();
    }

    final bool visible = TickerMode.valuesOf(context).enabled;
    if (visible == _pageVisible) return;
    _pageVisible = visible;

    _syncNativePaused(!visible);

    if (visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisible());
    }
  }

  // =========================================================
  // VISIBILITY
  // =========================================================

  void _waitForRoute() {
    if (!mounted) return;

    final Animation<double>? animation = ModalRoute.of(context)?.animation;

    if (animation == null || animation.status == AnimationStatus.completed) {
      _onRouteReady();
      return;
    }

    void listener(AnimationStatus status) {
      if (status != AnimationStatus.completed) return;
      animation.removeStatusListener(listener);
      _onRouteReady();
    }

    animation.addStatusListener(listener);
  }

  void _onRouteReady() {
    if (!mounted) return;
    _routeReady = true;

    _scrollPosition = Scrollable.maybeOf(context)?.position;
    _scrollPosition?.addListener(_scheduleCheckVisible);
    _scrollPosition?.isScrollingNotifier.addListener(_scheduleCheckVisible);

    if (_scrollPosition != null) {
      _settled = true;
      _checkVisible();
      return;
    }

    // Fixed/static placement (profile / onboarding): let the first frame
    // of the screen settle before creating the platform view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _settled = true;
      _checkVisible();
    });
  }

  void _scheduleCheckVisible() {
    if (_checkScheduled) return;
    _checkScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _checkVisible();
    });
  }

  bool get _isScrolling => _scrollPosition?.isScrollingNotifier.value ?? false;

  double? _distanceFromScreen() {
    final RenderObject? box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;

    final ScrollPosition? position = _scrollPosition;
    final RenderAbstractViewport? viewport = RenderAbstractViewport.maybeOf(
      box,
    );

    if (position != null &&
        viewport != null &&
        position.hasPixels &&
        position.hasViewportDimension) {
      final double itemTop = viewport.getOffsetToReveal(box, 0.0).offset;
      final double itemBottom = itemTop + box.size.height;
      final double viewTop = position.pixels;
      final double viewBottom = viewTop + position.viewportDimension;

      if (itemTop > viewBottom) return itemTop - viewBottom;
      if (itemBottom < viewTop) return viewTop - itemBottom;
      return 0;
    }

    final double top = box.localToGlobal(Offset.zero).dy;
    final double bottom = top + box.size.height;
    final double screenHeight = MediaQuery.sizeOf(context).height;

    if (top > screenHeight) return top - screenHeight;
    if (bottom < 0) return -bottom;
    return 0;
  }

  void _checkVisible() {
    if (!mounted || !_routeReady || !_pageVisible || _failed || !_settled) {
      return;
    }

    final double? distance = _distanceFromScreen();
    if (distance == null) {
      if (!_active) {
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (mounted) _checkVisible();
        });
      }
      return;
    }

    final double screenHeight = MediaQuery.sizeOf(context).height;

    if (_active) {
      _syncNativePaused(distance > screenHeight * _visibleScreens);
      return;
    }

    final bool near = distance <= screenHeight * _activateScreens;
    if (near != _near) setState(() => _near = near);

    if (_isScrolling) return;

    if (near) _activate();
  }

  void _activate() {
    setState(() => _active = true);
    updateKeepAlive();
    _load();
  }

  void _syncNativePaused(bool paused) {
    if (!_loaded || paused == _nativePaused) return;
    _nativePaused = paused;

    _channel
        .invokeMethod<void>('setPaused', {'slotId': _slotId, 'paused': paused})
        .catchError((_) {});
  }

  // =========================================================
  // LOAD
  // =========================================================

  String? _clean(String? v) {
    final String? t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  Future<void> _load() async {
    final String? key = widget.cacheKey;

    if (key != null) {
      final NativeAd? cached = AdManager.instance.takeCachedNativeAd(key);

      if (cached != null) {
        _ad = cached;
        if (mounted) setState(() => _loaded = true);

        WidgetsBinding.instance.addPostFrameCallback(
              (_) => _pageVisible ? _checkVisible() : _syncNativePaused(true),
        );

        return;
      }
    }

    final AdConfig config = await AdManager.instance.config;
    if (!mounted) return;

    final String? videoId = _clean(config.nativeVideo);
    final String? standardId = _clean(config.native);

    // Preferred unit first; after a failure the alternate one.
    final bool preferVideo = widget.isVideo != _useAlternateUnit;
    final String? adUnitId = preferVideo
        ? (videoId ?? standardId)
        : (standardId ?? videoId);

    debugPrint(
      '[NativeAd] slot=$_slotId isVideo=${widget.isVideo} '
          'alternate=$_useAlternateUnit video=$videoId standard=$standardId '
          '-> using $adUnitId',
    );

    // Config not ready yet (first screens after splash): wait and retry
    // instead of failing forever.
    if (adUnitId == null) {
      if (_configAttempt < _maxConfigRetries) {
        _configAttempt++;
        debugPrint(
          '[NativeAd] no ad unit id yet, retry $_configAttempt/$_maxConfigRetries',
        );
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) _load();
        });
        return;
      }
      debugPrint('[NativeAd] NO AD UNIT ID in config (giving up)');
      setState(() => _failed = true);
      return;
    }

    final bool isGam = adUnitId.startsWith('/');
    final String factoryId =
    widget.forceDark ? 'zuppeNativeDark' : 'zuppeNative';

    final NativeAdListener listener = NativeAdListener(
      onAdLoaded: (_) {
        debugPrint('[NativeAd] loaded $adUnitId');
        if (!mounted) return;
        setState(() => _loaded = true);
        WidgetsBinding.instance.addPostFrameCallback(
              (_) => _pageVisible ? _checkVisible() : _syncNativePaused(true),
        );
      },
      onAdFailedToLoad: (ad, error) {
        ad.dispose();
        _ad = null;
        debugPrint(
          '[NativeAd] FAILED $adUnitId factory=$factoryId '
              '(attempt ${_attempt + 1}): $error',
        );
        if (!mounted) return;

        if (_attempt < _maxRetries) {
          _attempt++;
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) _load();
          });
          return;
        }

        // Preferred unit exhausted: try the other unit once.
        final String? alternateId = preferVideo ? standardId : videoId;
        if (!_useAlternateUnit && alternateId != null && alternateId != adUnitId) {
          debugPrint('[NativeAd] switching to alternate unit $alternateId');
          _useAlternateUnit = true;
          _attempt = 0;
          _load();
          return;
        }

        setState(() => _failed = true);
      },
      onAdClicked: (_) => AdManager.instance.onAdClicked(),
    );

    final NativeAd ad = isGam
        ? NativeAd.fromAdManagerRequest(
      adUnitId: adUnitId,
      factoryId: factoryId,
      adManagerRequest: const AdManagerAdRequest(),
      nativeAdOptions: NativeAdOptions(
        mediaAspectRatio: MediaAspectRatio.landscape,
        videoOptions: VideoOptions(startMuted: true),
      ),
      customOptions: {'slotId': _slotId},
      listener: listener,
    )
        : NativeAd(
      adUnitId: adUnitId,
      factoryId: factoryId,
      request: const AdRequest(),
      nativeAdOptions: NativeAdOptions(
        mediaAspectRatio: MediaAspectRatio.landscape,
        videoOptions: VideoOptions(startMuted: true),
      ),
      customOptions: {'slotId': _slotId},
      listener: listener,
    );

    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_scheduleCheckVisible);
    _scrollPosition?.isScrollingNotifier.removeListener(_scheduleCheckVisible);
    _channel
        .invokeMethod<void>('remove', {'slotId': _slotId})
        .catchError((_) {});

    final NativeAd? ad = _ad;
    final String? key = widget.cacheKey;

    if (ad != null && _loaded && key != null) {
      AdManager.instance.cacheNativeAd(key, ad);
    } else {
      ad?.dispose();
    }

    super.dispose();
  }

  // =========================================================
  // UI
  // =========================================================

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_failed) return const SizedBox.shrink();
    try {
      if (_active && _loaded && _ad != null) {
        return Padding(
          padding: widget.padding,
          child: SizedBox(
            height: 250,
            width: double.infinity,
            child: AdWidget(ad: _ad!),
          ),
        );
      }

      // No shimmer while loading
      return const SizedBox.shrink();
    } catch (e) {
      debugPrint('[NativeAd] build error ---- $e');
    }
    return const SizedBox.shrink();
  }
}