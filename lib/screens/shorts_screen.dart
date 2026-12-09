import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../ads/interstitial_ad_widget.dart';
import '../models/reel_model.dart';
import '../repository/reels_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// SHORTS SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class ShortsScreen extends StatefulWidget {
  /// [isActive] is true when this tab is the visible bottom-nav tab.
  /// When false, all playing videos are paused immediately.
  const ShortsScreen({super.key, required this.isActive});

  final bool isActive;

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _adShowing = false;

  /// true when WE paused the video because the app lost focus.
  bool _wasPlayingBeforeFocusLoss = false;
  // ── Preloading Controller Pool ──────────────────────────────────────────────
  // We pre-initialize controllers for current + 1 ahead + 1 behind so the user
  // NEVER sees a loading spinner when scrolling. Each controller is reused (not
  // disposed on page change) until it falls more than 1 position away from the
  // current page. This gives instant video playback on every scroll.

  final Map<int, VideoPlayerController> _controllers = {};
  final Map<int, bool> _initialized = {};
  static const int _preloadAhead = 1; // how many reels to pre-init ahead
  static const int _keepBehind = 1;   // keep this many behind for back-scroll

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ReelsProvider>();
      if (provider.status == ReelsStatus.initial && provider.reels.isEmpty) {
        provider.initAtAppStart();
      } else if (provider.reels.isNotEmpty) {
        _preloadAround(0, provider.reels);
      }
    });
  }

  // ── Preload controllers around [page] ────────────────────────────────────────
  Future<void> _preloadAround(int page, List<ReelModel> reels) async {
    final total = reels.length;
    if (total == 0) return;

    // Range of indices to keep initialized
    final keepFrom = (page - _keepBehind).clamp(0, total - 1);
    final keepTo = (page + _preloadAhead).clamp(0, total - 1);

    // Dispose controllers that are too far away
    final toRemove = _controllers.keys
        .where((i) => i < keepFrom || i > keepTo)
        .toList();
    for (final i in toRemove) {
      _controllers[i]?.dispose();
      _controllers.remove(i);
      _initialized.remove(i);
    }

    // Initialize any missing controllers in range
    for (int i = keepFrom; i <= keepTo; i++) {
      if (_controllers.containsKey(i)) continue;
      _initControllerAt(i, reels[i]);
    }
  }

  Future<void> _initControllerAt(int index, ReelModel reel) async {
    final url = reel.videoUrl;
    final lower = url.toLowerCase();
    final isPlayable = lower.contains('.mp4') ||
        lower.contains('.m3u8') ||
        lower.contains('.webm') ||
        lower.contains('.mov');
    if (!isPlayable) return;

    try {
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
      _controllers[index] = ctrl;
      await ctrl.initialize();
      ctrl.setLooping(true);
      _initialized[index] = true;
      if (!mounted) return;

      // Auto-play the current page as soon as it's ready
      if (index == _currentPage && widget.isActive && !_adShowing) {
        ctrl.play();
      }

      // Rebuild so the VideoPlayer widget appears
      if (mounted) setState(() {});
    } catch (_) {
      _initialized[index] = false;
    }
  }

  // ── App lifecycle: pause when app goes to background ─────────────────────────
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controllers[_currentPage];

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // An interstitial opens its own screen, so the app goes inactive.
      if (c != null && c.value.isPlaying) {
        _wasPlayingBeforeFocusLoss = true;
        c.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_adShowing) {
        // The ad's onDone resumes the video. Safety net in case that
        // callback never arrives, so the video can't stay paused forever.
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted && _adShowing) {
            _adShowing = false;
            if (widget.isActive) _resumeCurrent();
          }
        });
        return;
      }
      // Back from the background: resume only if it was playing before.
      if (_wasPlayingBeforeFocusLoss) {
        _wasPlayingBeforeFocusLoss = false;
        if (widget.isActive) _resumeCurrent();
      }
    }
  }
  // ── Tab visibility ───────────────────────────────────────────────────────────
  @override
  void didUpdateWidget(ShortsScreen old) {
    super.didUpdateWidget(old);
    if (!widget.isActive && old.isActive) {
      _pauseCurrent();
    } else if (widget.isActive && !old.isActive) {
      _resumeCurrent();
    }
  }

  void _pauseCurrent() => _controllers[_currentPage]?.pause();
  void _resumeCurrent() {
    final ctrl = _controllers[_currentPage];
    if (ctrl != null && (_initialized[_currentPage] ?? false)) {
      ctrl.play();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    _controllers.clear();
    _initialized.clear();
    super.dispose();
  }

  // ── On Page Changed ──────────────────────────────────────────────────────────
  void _onPageChanged(int index, List<ReelModel> reels) {
    // Pause the previous page
    _controllers[_currentPage]?.pause();

    setState(() => _currentPage = index);

    // Play immediately if ready, but never while an ad is showing
    final ctrl = _controllers[index];
    if (!_adShowing &&
        ctrl != null &&
        (_initialized[index] ?? false) &&
        widget.isActive) {
      ctrl.play();
    }

    // Pre-load surrounding pages
    _preloadAround(index, reels);

    // Interstitial ad (your existing scroll counter)
    InterstitialAdWidget.onShortsScrolled(
      onWillShow: () {
        _adShowing = true;
        _pauseCurrent(); // pause before the ad opens
      },
      onDone: () {
        _adShowing = false; // ad closed or failed
        if (mounted && widget.isActive) _resumeCurrent();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Consumer<ReelsProvider>(
      builder: (context, provider, _) {
        // If we have cached reels, display the feed immediately with zero loading time!
        if (provider.reels.isNotEmpty) {
          // Kick off preloading the first time reels become available
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _preloadAround(_currentPage, provider.reels);
          });
          return _buildReelsFeed(provider);
        }

        return switch (provider.status) {
          ReelsStatus.initial => _buildLoading(),
          ReelsStatus.loading => _buildLoading(),
          ReelsStatus.error => _buildError(provider),
          ReelsStatus.success => _buildEmpty(),
        };
      },
    );
  }

  // ── Loading ────────────────────────────────────────────────────────────────
  Widget _buildLoading() {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF00D26A), strokeWidth: 2),
            SizedBox(height: 16),
            Text(
              'Loading Shorts...',
              style: TextStyle(color: Color(0xFF8E8E93), fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  // ── Error ──────────────────────────────────────────────────────────────────
  Widget _buildError(ReelsProvider provider) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                color: Color(0xFFE50914),
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'Failed to load Shorts',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                provider.errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: provider.refresh,
                icon: const Icon(Icons.refresh_rounded, color: Colors.black),
                label: const Text(
                  'Retry',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00D26A),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty ──────────────────────────────────────────────────────────────────
  Widget _buildEmpty() {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam_off_rounded,
              color: Color(0xFF8E8E93),
              size: 48,
            ),
            SizedBox(height: 16),
            Text(
              'No Shorts available',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  // ── Feed ───────────────────────────────────────────────────────────────────
  Widget _buildReelsFeed(ReelsProvider provider) {
    final reels = provider.reels;

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: _buildOverlayAppBar(reels.length),
      body: RefreshIndicator(
        color: const Color(0xFF00D26A),
        backgroundColor: const Color(0xFF1E2028),
        edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
        onRefresh: () async {
          _pauseCurrent();
          // Dispose all controllers since reels list will change
          for (final ctrl in _controllers.values) {
            ctrl.dispose();
          }
          _controllers.clear();
          _initialized.clear();
          await provider.refresh();
          if (!mounted) return;
          setState(() => _currentPage = 0);
          if (_pageController.hasClients) _pageController.jumpToPage(0);
          // Preload fresh reels from page 0
          _preloadAround(0, provider.reels);
        },
        child: PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          itemCount: reels.length,
          onPageChanged: (i) => _onPageChanged(i, reels),
          itemBuilder: (context, index) {
            final ctrl = _controllers[index];
            final isReady = _initialized[index] ?? false;
            return _ReelPage(
              key: ValueKey('reel_$index'),
              reel: reels[index],
              controller: (isReady && ctrl != null) ? ctrl : null,
              isActive: index == _currentPage && widget.isActive,
              onTapToggle: () {
                final c = _controllers[index];
                if (c == null) return;
                if (c.value.isPlaying) {
                  c.pause();
                } else {
                  c.play();
                }
                setState(() {}); // rebuild to show/hide play icon
              },
            );
          },
        ),
      ),
    );
  }

  AppBar _buildOverlayAppBar(int count) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Row(
        children: [
          const Text(
            'Shorts',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF00D26A),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'LIVE',
              style: TextStyle(
                color: Colors.black,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded, color: Colors.white),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.camera_alt_outlined, color: Colors.white),
          onPressed: () {},
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SINGLE REEL PAGE
// Now stateless in terms of video loading — controller is passed in from
// the parent pool, already initialized and ready to play instantly.
// ─────────────────────────────────────────────────────────────────────────────

class _ReelPage extends StatefulWidget {
  const _ReelPage({
    super.key,
    required this.reel,
    required this.controller,
    required this.isActive,
    required this.onTapToggle,
  });

  final ReelModel reel;
  final VideoPlayerController? controller; // null = still buffering
  final bool isActive;
  final VoidCallback onTapToggle;

  @override
  State<_ReelPage> createState() => _ReelPageState();
}

class _ReelPageState extends State<_ReelPage> {
  bool _showControls = false;
  bool _liked = false;
  int _likeCount = 0;

  @override
  void initState() {
    super.initState();
    _likeCount = widget.reel.likes ?? 0;
    // Listen to controller so the play/pause icon updates in real time
    widget.controller?.addListener(_onVideoUpdate);
  }

  @override
  void didUpdateWidget(_ReelPage old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onVideoUpdate);
      widget.controller?.addListener(_onVideoUpdate);
    }
  }

  void _onVideoUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onVideoUpdate);
    super.dispose();
  }

  void _handleTap() {
    setState(() => _showControls = true);
    widget.onTapToggle();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _toggleLike() {
    setState(() {
      _liked = !_liked;
      _likeCount += _liked ? 1 : -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isReady = ctrl != null && ctrl.value.isInitialized;
    final isPlaying = ctrl?.value.isPlaying ?? false;

    return GestureDetector(
      onTap: _handleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Video / Thumbnail background ──────────────────────────────────
          _buildBackground(ctrl, isReady),

          // ── Dark gradient: bottom overlay ─────────────────────────────────
          const _BottomGradient(),

          // ── Top gradient: status-bar area ─────────────────────────────────
          const _TopGradient(),

          // ── Play / Pause indicator (only when tapped or paused by user) ───
          if (_showControls || (isReady && !isPlaying))
            Center(
              child: AnimatedOpacity(
                opacity: _showControls ? 1 : 0.6,
                duration: const Duration(milliseconds: 150),
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
            ),

          // ── Thin buffering indicator at the top (only during initial buffer) ──
          if (!isReady)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                backgroundColor: Colors.transparent,
                color: Color(0xFF00D26A),
                minHeight: 2,
              ),
            ),

          // ── Progress bar ──────────────────────────────────────────────────
          if (isReady)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: VideoProgressIndicator(
                ctrl,
                allowScrubbing: true,
                padding: EdgeInsets.zero,
                colors: const VideoProgressColors(
                  playedColor: Color(0xFF00D26A),
                  bufferedColor: Colors.white24,
                  backgroundColor: Colors.white10,
                ),
              ),
            ),

          // ── Right-side action buttons ─────────────────────────────────────
          Positioned(right: 12, bottom: 100, child: _buildSideActions()),

          // ── Bottom: title + description + author ──────────────────────────
          Positioned(
            left: 16,
            right: 80,
            bottom: 28,
            child: _buildBottomInfo(),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground(VideoPlayerController? ctrl, bool isReady) {
    if (isReady && ctrl != null) {
      return FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: ctrl.value.size.width,
          height: ctrl.value.size.height,
          child: VideoPlayer(ctrl),
        ),
      );
    }

    final thumb = widget.reel.thumbnail;
    if (thumb != null && thumb.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: thumb,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(color: const Color(0xFF111216)),
        errorWidget: (_, __, ___) => Container(color: const Color(0xFF1A1C24)),
      );
    }

    // Show thumbnail placeholder while controller initializes — no icon
    return Container(color: const Color(0xFF111216));
  }

  Widget _buildSideActions() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SideActionBtn(
          icon: _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          iconColor: _liked ? const Color(0xFFE50914) : Colors.white,
          label: _likeCount > 0 ? _formatCount(_likeCount) : 'Like',
          onTap: _toggleLike,
        ),
        const SizedBox(height: 20),
        _SideActionBtn(
          icon: Icons.chat_bubble_outline_rounded,
          label: 'Comment',
          onTap: () {},
        ),
        const SizedBox(height: 20),
        _SideActionBtn(icon: Icons.reply_rounded, label: 'Share', onTap: () {}),
        const SizedBox(height: 20),
        if (widget.reel.views != null)
          _SideActionBtn(
            icon: Icons.bar_chart_rounded,
            label: _formatCount(widget.reel.views!),
            onTap: () {},
          ),
      ],
    );
  }

  Widget _buildBottomInfo() {
    final reel = widget.reel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (reel.author != null)
          Row(
            children: [
              const CircleAvatar(
                radius: 14,
                backgroundColor: Color(0xFF262730),
                child: Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                reel.author!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 1.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Follow',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        if (reel.author != null) const SizedBox(height: 8),
        if (reel.title != null)
          Text(
            reel.title!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.3,
              shadows: [Shadow(blurRadius: 6, color: Colors.black)],
            ),
          ),
        if (reel.description != null && reel.description!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            reel.description!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xCCFFFFFF),
              fontSize: 12.5,
              height: 1.4,
              shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
            ),
          ),
        ],
        if (reel.duration != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '⏱  ${reel.duration}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _formatCount(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HELPER WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _BottomGradient extends StatelessWidget {
  const _BottomGradient();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      height: 320,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xDD000000), Colors.transparent],
          ),
        ),
      ),
    );
  }
}

class _TopGradient extends StatelessWidget {
  const _TopGradient();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 120,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x99000000), Colors.transparent],
          ),
        ),
      ),
    );
  }
}

class _SideActionBtn extends StatelessWidget {
  const _SideActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: iconColor,
            size: 30,
            shadows: const [Shadow(blurRadius: 6, color: Colors.black54)],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
            ),
          ),
        ],
      ),
    );
  }
}
