import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../ads/ad_manager.dart';
import '../ads/native_ad_widget.dart';
import '../models/model_movie.dart';

/// PlayScreen now uses the advanced Studio player (landscape / fullscreen,
/// double-tap seek, episodes sheet with ad-unlock, next / previous).
/// Same constructor as before, so Home and NovelHub keep working unchanged.
class PlayScreen extends StatefulWidget {
  const PlayScreen({
    super.key,
    required this.hitv,
    this.allItems = const [],
    this.adShown = false,
  });

  final Hitv hitv;

  /// Kept for compatibility with the home screen (not used by the player).
  final List<Hitv> allItems;

  /// True if an interstitial ad was already shown right before opening this screen.
  final bool adShown;

  /// Opens the play screen. Every movie card click triggers Qureka fallback,
  /// then navigates to the video details/preview page.
  static void open(
      BuildContext context,
      Hitv hitv,
      List<Hitv> allItems, {
        bool replace = false,
      }) {
    void go() {
      if (!context.mounted) return;
      final route = MaterialPageRoute(
        builder: (_) => PlayScreen(
          hitv: hitv,
          allItems: allItems,
        ),
      );
      if (replace) {
        Navigator.pushReplacement(context, route);
      } else {
        Navigator.push(context, route);
      }
    }

    // Every video press shows Qureka (regardless of AdX status).
    AdManager.instance.showQureka(onDone: go);
  }

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> with WidgetsBindingObserver {
  // ── Colors (primary palette of the home / old play screen) ────────────────
  static const Color green = Color(0xFF00D26A);
  static const Color selectedFill = Color(0xFF0F3D2A);
  static const Color darkCard = Color(0xFF1E2028);
  static const Color _bg = Color(0xFF111216);
  static const Color _grey = Color(0xFF8E8E93);

  /// Height of the video / poster area in portrait.
  static const double _playerHeight = 300;
  static const int _relatedAdEvery = 7;
  late final List<Hitv> _related;
  bool _descExpanded = false;

  // ── Data from Hitv ────────────────────────────────────────────────────────
  String get _title => widget.hitv.title ?? '';
  String get _posterUrl => (widget.hitv.posterUrl ?? '').trim();
  String get _videoUrl => (widget.hitv.trailerUrl ?? '').trim();

  // ── Video ─────────────────────────────────────────────────────────────────
  VideoPlayerController? _controller;

  /// false = "Watch Now" landing page, true = player (after the ad).
  bool _started = false;
  bool _starting = false;

  bool _initialized = false;
  bool _hasError = false;
  bool _showControls = true;
  bool _isChangingEpisode = false;
  bool _showForwardIndicator = false;
  bool _showBackwardIndicator = false;
  double? _lastDoubleTapDx;
  bool _lastWasLandscape = false;

  // ── Episodes ──────────────────────────────────────────────────────────────
  static const int totalEpisodes = 20;

  // Episode 0 = Trailer (free). Numbered episodes are locked until an ad is watched.
  static const int unlockedEpisodes = 0;

  int _selectedEpisode = 0;
  final Set<int> _adUnlockedEpisodes = {};
  bool _wasPlayingBeforeFocusLoss = false;
  bool _isLocked(int episode) =>
      episode > unlockedEpisodes && !_adUnlockedEpisodes.contains(episode);

  // ---------------------------------------------------------------------------
  // INIT / DISPOSE
  // ---------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _related = _relatedItems();
    // If ad was already shown right before opening this screen (e.g. 3rd click),
    // start the player immediately without making user click "Watch Now" or see another ad.
    if (widget.adShown) {
      _started = true;
      _allowAllOrientations();
      _initializeVideo();
    }
  }

  /// Watch Now -> interstitial (AdX if available, Qureka if not) -> start video.
  void _onWatchNow() {
    if (_starting || _started) return;
    _starting = true;

    AdManager.instance.showInterstitial(() {
      if (!mounted) return;
      setState(() => _started = true);
      _allowAllOrientations();
      _initializeVideo();
    });
  }


  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !_initialized) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      // An interstitial opens its own activity, so the app goes inactive.
      if (c.value.isPlaying) {
        _wasPlayingBeforeFocusLoss = true;
        c.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      // Ad closed / user is back: continue only if it was playing before.
      if (_wasPlayingBeforeFocusLoss) {
        _wasPlayingBeforeFocusLoss = false;
        c.play();
      }
    }
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    final c = _controller;
    if (c != null) {
      c.removeListener(_videoListener);
      c.dispose();
    }

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!mounted) return;

    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return;

    final FlutterView view = views.first;
    final Size size = view.physicalSize / view.devicePixelRatio;
    final bool isLandscape = size.width > size.height;

    if (_lastWasLandscape == isLandscape) return;
    _lastWasLandscape = isLandscape;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (isLandscape) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
      if (!mounted) return;
      setState(() => _showControls = true);
    });
  }

  // ---------------------------------------------------------------------------
  // ORIENTATION
  // ---------------------------------------------------------------------------
  Future<void> _allowAllOrientations() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _setLandscape() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _lastWasLandscape = true;
  }

  Future<void> _setPortrait() async {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _lastWasLandscape = false;
  }

  // ---------------------------------------------------------------------------
  // VIDEO
  // ---------------------------------------------------------------------------
  Future<void> _initializeVideo() async {
    try {
      if (_videoUrl.isEmpty) throw Exception('Video URL is empty.');

      final Uri uri = Uri.parse(_videoUrl);
      if (!uri.hasScheme) throw Exception('Invalid video URL.');

      final controller = VideoPlayerController.networkUrl(uri);
      _controller = controller;

      await controller.initialize();
      if (!mounted) return;

      controller.addListener(_videoListener);

      setState(() {
        _initialized = true;
        _hasError = false;
      });

      await controller.play();
    } catch (e) {
      debugPrint('VIDEO PLAYER ERROR: $e');
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _initialized = false;
      });
    }
  }

  void _videoListener() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;

    final duration = c.value.duration;
    if (duration <= Duration.zero) return;

    if (c.value.position >= duration && !c.value.isPlaying) {
      if (!mounted) return;
      setState(() => _showControls = true);
    }
  }

  Future<void> _togglePlayPause() async {
    final c = _controller;
    if (!_initialized || c == null) return;

    try {
      if (c.value.isPlaying) {
        await c.pause();
      } else {
        if (c.value.position >= c.value.duration) {
          await c.seekTo(Duration.zero);
        }
        await c.play();
      }
      if (!mounted) return;
      setState(() {});
    } catch (e) {
      debugPrint('Play/Pause Error: $e');
    }
  }

  Future<void> _seekRelative({required bool forward}) async {
    final c = _controller;
    if (c == null || !_initialized) return;

    final position = c.value.position;
    final duration = c.value.duration;

    Duration target = forward
        ? position + const Duration(seconds: 10)
        : position - const Duration(seconds: 10);

    if (target < Duration.zero) target = Duration.zero;
    if (target > duration) target = duration;

    try {
      await c.seekTo(target);
      if (!c.value.isPlaying) await c.play();
    } catch (e) {
      debugPrint('Seek Error: $e');
    }

    if (!mounted) return;
    setState(() {
      _showForwardIndicator = forward;
      _showBackwardIndicator = !forward;
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() {
        _showForwardIndicator = false;
        _showBackwardIndicator = false;
      });
    });
  }

  void _toggleControls() {
    if (!_initialized) return;
    setState(() => _showControls = !_showControls);
  }

  Future<void> _toggleFullscreen() async {
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    if (isLandscape) {
      await _setPortrait();
    } else {
      await _setLandscape();
    }
    if (!mounted) return;
    setState(() => _showControls = true);
  }

  Future<void> _closePlayer() async {
    await _setPortrait();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _openExternally() async {
    if (_videoUrl.isEmpty) return;
    await launchUrl(Uri.parse(_videoUrl), mode: LaunchMode.externalApplication);
  }

  // ---------------------------------------------------------------------------
  // EPISODES
  // ---------------------------------------------------------------------------
  Future<void> _selectEpisode(int episode, BuildContext sheetContext) async {
    Navigator.of(sheetContext).pop();
    if (_isLocked(episode)) {
      await Future.delayed(const Duration(milliseconds: 150));
    }
    await _changeEpisode(episode);
  }

  Future<void> _nextEpisode() async {
    if (_selectedEpisode >= totalEpisodes) return;
    await _changeEpisode(_selectedEpisode + 1);
  }

  Future<void> _previousEpisode() async {
    if (_selectedEpisode <= 0) return;
    await _changeEpisode(_selectedEpisode - 1);
  }

  Future<void> _changeEpisode(int episode) async {
    if (_isLocked(episode)) {
      if (!mounted) return;
      _showUnlockDialog(episode);
      return;
    }

    final c = _controller;
    if (c == null || !_initialized) return;

    try {
      setState(() => _isChangingEpisode = true);

      _selectedEpisode = episode;

      // Every episode starts from 00:00
      await c.pause();
      await c.seekTo(Duration.zero);
      await c.play();

      if (!mounted) return;
      setState(() {
        _showControls = false;
        _isChangingEpisode = false;
      });
    } catch (e) {
      debugPrint('Episode Start Error: $e');
      if (!mounted) return;
      setState(() => _isChangingEpisode = false);
    }
  }

  void _showUnlockDialog(int episode) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF17171D),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_rounded, color: green, size: 36),
                const SizedBox(height: 14),
                Text('Episode $episode is locked',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('Watch an ad to unlock this episode, or cancel.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 13)),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22)),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          _controller?.pause();
                          AdManager.instance.showInterstitial(() {
                            if (!mounted) return;
                            setState(() => _adUnlockedEpisodes.add(episode));
                            _changeEpisode(episode);
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22)),
                        ),
                        child: const Text('Watch Ad',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEpisodes() {
    if (!_initialized) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      enableDrag: true,
      builder: (BuildContext sheetContext) {
        final double screenHeight = MediaQuery.of(sheetContext).size.height;

        return SafeArea(
          top: false,
          child: Container(
            height: screenHeight * 0.48,
            decoration: const BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white30,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 14),

                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildSmallPoster(width: 38, height: 48),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(_title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close,
                            color: Colors.white, size: 20),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text('Episodes',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 12),

                // Episode grid
                Expanded(
                  child: GridView.builder(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    itemCount: totalEpisodes + 1,
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      crossAxisSpacing: 9,
                      mainAxisSpacing: 9,
                      childAspectRatio: 1.35,
                    ),
                    itemBuilder: (context, index) {
                      final int episode = index; // 0 = Trailer
                      final bool locked = _isLocked(episode);
                      final bool selected = episode == _selectedEpisode;

                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _selectEpisode(episode, sheetContext),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: selected ? selectedFill : darkCard,
                            borderRadius: BorderRadius.circular(5),
                            border: selected
                                ? Border.all(color: green, width: 1.2)
                                : null,
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: Text(
                                  episode == 0 ? 'Trailer' : '$episode',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: selected ? green : Colors.white,
                                    fontSize: episode == 0 ? 10.5 : 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (locked)
                                const Positioned(
                                  top: 3,
                                  right: 3,
                                  child: Icon(Icons.lock_rounded,
                                      color: Color(0xFF8E8E93), size: 11),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Unlock button
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 5, 12, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 43,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Color(0xFF262730),
                            content: Text('Unlock all episodes is coming soon.',
                                style: TextStyle(color: Colors.white)),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24)),
                      ),
                      child: const Text('Unlock all episodes',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SMALL HELPERS
  // ---------------------------------------------------------------------------
  Widget _buildSmallPoster({required double width, required double height}) {
    Widget fallback() => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined,
          color: Colors.white54, size: 20),
    );

    if (_posterUrl.isEmpty) return fallback();

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        _posterUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : Container(
          width: width,
          height: height,
          color: Colors.white10,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Colors.white54),
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '${h.toString().padLeft(2, '0')}:$m:$s' : '$m:$s';
  }

  Widget _sidePlaybackButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.12),
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _seekBadge({required IconData icon}) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black.withOpacity(0.45),
      ),
      child: Icon(icon, color: Colors.white, size: 34),
    );
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Landscape (after the video started) = full screen player.
    final isLandscape = _started &&
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Scaffold(
      backgroundColor: isLandscape ? Colors.black : _bg,
      body: isLandscape
          ? _buildPlayer(fullscreen: true)
          : SafeArea(bottom: false, child: _buildPortraitPage()),
    );
  }

  // ---------------------------------------------------------------------------
  // PORTRAIT PAGE: 300px player/poster, info, Watch Now, related videos
  // ---------------------------------------------------------------------------
  Widget _buildPortraitPage() {
    return Column(
      children: [
        SizedBox(
          height: _playerHeight,
          width: double.infinity,
          child: _started
              ? _buildPlayer(fullscreen: false)
              : _buildPosterArea(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _buildInfo(),
              if (!_started) _buildWatchNowButton(),
              if (_related.isNotEmpty) ... _buildRelatedChildren(),
            ],
          ),
        ),
      ],
    );
  }

  /// Poster + big play button (before the video starts).
  Widget _buildPosterArea() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: Colors.black),
        if (_posterUrl.isNotEmpty)
          Image.network(
            _posterUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Center(
              child: Icon(Icons.movie, color: Colors.white24, size: 48),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black54,
                    Colors.transparent,
                    Colors.black.withOpacity(0.6),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Tap anywhere / the play icon = Watch Now
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onWatchNow,
            child: Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                  border: Border.all(color: green, width: 2),
                ),
                child: const Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 40),
              ),
            ),
          ),
        ),
        Positioned(
          top: 4,
          left: 4,
          child: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildInfo() {
    final h = widget.hitv;

    final meta = <String>[
      if (h.year != null) '${h.year}',
      if (h.country != null && h.country!.isNotEmpty) h.country!,
      if (h.type != null && h.type!.isNotEmpty) h.type!,
    ].join('  |  ');

    final desc = (h.description ?? '').trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              if (h.rating != null) ...[
                const Icon(Icons.star_rounded,
                    color: Color(0xFFFFC107), size: 16),
                const SizedBox(width: 3),
                Text(h.rating!.toStringAsFixed(1),
                    style: const TextStyle(
                        color: Color(0xFFFFC107),
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _grey, fontSize: 13)),
              ),
            ],
          ),
          if (h.genres.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: h.genres.take(4).map((g) {
                return Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: darkCard,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(g,
                      style:
                      const TextStyle(color: Colors.white70, fontSize: 11)),
                );
              }).toList(),
            ),
          ],
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => setState(() => _descExpanded = !_descExpanded),
              child: Text(
                desc,
                maxLines: _descExpanded ? null : 3,
                overflow:
                _descExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                style: const TextStyle(
                    color: _grey, fontSize: 13.5, height: 1.4),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWatchNowButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton.icon(
          onPressed: _onWatchNow,
          icon: const Icon(Icons.play_arrow_rounded, size: 24),
          label: const Text('Watch Now',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          style: ElevatedButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.black,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24)),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // RELATED VIDEOS (same genre first, then same type)
  // ---------------------------------------------------------------------------
  List<Hitv> _relatedItems() {
    final current = widget.hitv;

    final candidates = widget.allItems.where(
          (e) => !identical(e, current) && '${e.title}' != '${current.title}',
    );

    final scored = <MapEntry<Hitv, int>>[];
    for (final e in candidates) {
      final sharedGenres =
          e.genres.where((g) => current.genres.contains(g)).length;
      final sameType = (e.type != null && e.type == current.type) ? 1 : 0;
      final score = sharedGenres * 2 + sameType;
      if (score > 0) scored.add(MapEntry(e, score));
    }

    scored.sort((a, b) {
      final byScore = b.value.compareTo(a.value);
      if (byScore != 0) return byScore;
      return (b.key.rating ?? 0).compareTo(a.key.rating ?? 0);
    });

    return scored.map((e) => e.key).take(20).toList();
  }

  List<Widget> _buildRelatedChildren() {
    var adIndex = 0;

    Widget ad(EdgeInsetsGeometry padding) {
      final n = adIndex++;
      return NativeAdWidget(
        key: ValueKey('play_related_ad_$n'),
        cacheKey: 'play_related_ad_$n',
        forceDark: true,
        padding: padding,
      );
    }

    final children = <Widget>[
      // Native ad BEFORE the "More like this" heading
      ad(const EdgeInsets.fromLTRB(16, 16, 16, 0)),

      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Text(
          widget.hitv.genres.isNotEmpty
              ? 'More ${widget.hitv.genres.first} for you'
              : 'More like this',
          style: const TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    ];

    for (var i = 0; i < _related.length; i++) {
      // Native ad before items 7, 14, ... (not before item 0: the ad above
      // the heading already covers the start of the list)
      if (i > 0 && i % _relatedAdEvery == 0) {
        children.add(ad(const EdgeInsets.fromLTRB(16, 0, 16, 12)));
      }

      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _relatedTile(_related[i]),
        ),
      );
    }
    return children;
  }

  Widget _relatedTile(Hitv item) {
    final meta = <String>[
      if (item.year != null) '${item.year}',
      if (item.type != null && item.type!.isNotEmpty) item.type!,
    ].join(' • ');

    Widget fallback() => Container(
      color: darkCard,
      child: const Icon(Icons.movie, color: _grey),
    );

    return InkWell(
      // Counts as a video click (every 3rd = interstitial) and replaces this
      // screen so the back stack doesn't pile up.
      onTap: () {
        _controller?.pause();
        PlayScreen.open(
          context,
          item,
          widget.allItems,
          replace: true,
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 130,
              height: 78,
              child: item.posterUrl != null && item.posterUrl!.isNotEmpty
                  ? Image.network(
                item.posterUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback(),
              )
                  : fallback(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Color(0xFFFFC107), size: 14),
                    const SizedBox(width: 2),
                    Text(item.rating?.toStringAsFixed(1) ?? '-',
                        style: const TextStyle(
                            color: Color(0xFFFFC107), fontSize: 12)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                          const TextStyle(color: _grey, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(item.genres.take(3).join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _grey, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayer({required bool fullscreen}) {
    if (_hasError) return fullscreen ? _buildError() : _buildCompactError();

    if (!_initialized || _controller == null) {
      return const Center(child: CircularProgressIndicator(color: green));
    }

    final controller = _controller!;
    final double videoWidth = controller.value.size.width;
    final double videoHeight = controller.value.size.height;
    final double halfWidth = MediaQuery.sizeOf(context).width / 2;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleControls,
      onDoubleTapDown: (d) => _lastDoubleTapDx = d.localPosition.dx,
      onDoubleTap: () {
        final width = MediaQuery.sizeOf(context).width;
        final dx = _lastDoubleTapDx ?? (width / 2);
        _seekRelative(forward: dx > width / 2);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Video
          Container(
            color: Colors.black,
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: videoWidth,
                height: videoHeight,
                child: VideoPlayer(controller),
              ),
            ),
          ),

          if (_isChangingEpisode)
            Container(
              color: Colors.black26,
              alignment: Alignment.center,
              child: const CircularProgressIndicator(color: green),
            ),

          // Seek indicators
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: halfWidth,
            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: _showBackwardIndicator ? 1 : 0,
                  child: _seekBadge(icon: Icons.replay_10_rounded),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: halfWidth,
            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: _showForwardIndicator ? 1 : 0,
                  child: _seekBadge(icon: Icons.forward_10_rounded),
                ),
              ),
            ),
          ),

          // Top gradient
          if (_showControls)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: fullscreen ? 95 : 105,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
              ),
            ),

          if (_showControls) _buildTopBar(fullscreen),

          // Center controls
          if (_showControls)
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _sidePlaybackButton(
                      icon: Icons.skip_previous_rounded,
                      onTap: _previousEpisode),
                  const SizedBox(width: 22),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _togglePlayPause,
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.22),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withOpacity(0.35), width: 1),
                      ),
                      child: Icon(
                        controller.value.isPlaying
                            ? Icons.pause
                            : Icons.play_arrow,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                  const SizedBox(width: 22),
                  _sidePlaybackButton(
                      icon: Icons.skip_next_rounded, onTap: _nextEpisode),
                ],
              ),
            ),

          // Bottom controls
          if (_showControls)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.only(
                    left: 14, right: 14, bottom: fullscreen ? 8 : 5, top: 45),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                child: _buildFullscreenControls(fullscreen),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopBar(bool fullscreen) {
    final Widget row = Row(
      children: [
        IconButton(
          onPressed: _closePlayer,
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
        ),
        Expanded(
          child: Text(
            fullscreen
                ? (_selectedEpisode == 0 ? 'Trailer' : 'EP $_selectedEpisode')
                : _title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        if (!fullscreen)
          IconButton(
            onPressed: _showEpisodes,
            icon:
            const Icon(Icons.layers_rounded, color: Colors.white, size: 22),
          ),
      ],
    );

    if (fullscreen) {
      return Positioned(top: 4, left: 8, right: 8, child: row);
    }

    return Positioned(
      top: 2,
      left: 4,
      right: 4,
      child: SafeArea(bottom: false, child: row),
    );
  }

  Widget _buildError() {
    final hasUrl = _videoUrl.isNotEmpty;

    return Stack(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(25),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: Colors.white70, size: 55),
                const SizedBox(height: 15),
                const Text('Unable to play video',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                  'This link can\'t be played inside the app (for example a YouTube link).',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
                const SizedBox(height: 20),
                if (hasUrl)
                  ElevatedButton.icon(
                    onPressed: _openExternally,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open in browser / YouTube'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.black,
                    ),
                  ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _closePlayer,
                  child: const Text('Go Back',
                      style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Error view that fits inside the 300px player box.
  Widget _buildCompactError() {
    return Stack(
      children: [
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: Colors.white70, size: 40),
              const SizedBox(height: 8),
              const Text('Unable to play video',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (_videoUrl.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: _openExternally,
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Open in browser / YouTube'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.black,
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          top: 4,
          left: 4,
          child: IconButton(
            onPressed: _closePlayer,
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildFullscreenControls(bool fullscreen) {
    final controller = _controller!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        VideoProgressIndicator(
          controller,
          allowScrubbing: true,
          padding: const EdgeInsets.symmetric(vertical: 5),
          colors: const VideoProgressColors(
            playedColor: green,
            bufferedColor: Colors.white38,
            backgroundColor: Colors.white24,
          ),
        ),
        Row(
          children: [
            IconButton(
              onPressed: _togglePlayPause,
              icon: Icon(
                controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
              ),
            ),
            ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: controller,
              builder: (context, value, child) => Text(
                '${_formatDuration(value.position)} / ${_formatDuration(value.duration)}',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: _showEpisodes,
              icon: const Icon(Icons.layers_rounded, color: Colors.white),
            ),
            IconButton(
              onPressed: _toggleFullscreen,
              icon: Icon(
                  fullscreen
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                  color: Colors.white),
            ),
          ],
        ),
      ],
    );
  }
}