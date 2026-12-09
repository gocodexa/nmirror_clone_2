import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../ads/ad_manager.dart';

class StudioVideoPlayerScreen extends StatefulWidget {
  final String videoUrl;
  final String title;
  final String posterUrl;

  const StudioVideoPlayerScreen({
    super.key,
    required this.videoUrl,
    required this.title,
    required this.posterUrl,
  });

  @override
  State<StudioVideoPlayerScreen> createState() =>
      _StudioVideoPlayerScreenState();
}

class _StudioVideoPlayerScreenState
    extends State<StudioVideoPlayerScreen>
    with WidgetsBindingObserver {

  // =========================================================
  // COLORS
  // =========================================================

  static const Color yellow =
  Color(0xFFFFE000);

  static const Color purple =
  Color(0xFF5715C8);

  static const Color darkCard =
  Color(0xFF24242B);

  // =========================================================
  // VIDEO
  // =========================================================

  VideoPlayerController? _controller;

  bool _initialized = false;
  bool _hasError = false;

  bool _showControls = true;

  bool _isChangingEpisode = false;

  bool _showForwardIndicator = false;
  bool _showBackwardIndicator = false;

  double? _lastDoubleTapDx;

  // =========================================================
  // ORIENTATION
  // =========================================================

  bool _lastWasLandscape = false;

  // =========================================================
  // EPISODES
  // =========================================================

  static const int totalEpisodes = 20;

  // Episode 0 is the Trailer tile — the only free/unlocked tile.
  // Every numbered episode (1..totalEpisodes) is locked.
  static const int unlockedEpisodes = 0;

  int _selectedEpisode = 0;

  // Episodes unlocked for this session by watching a "Watch Ad" dialog.
  final Set<int> _adUnlockedEpisodes = {};

  bool _isLocked(int episode) =>
      episode > unlockedEpisodes && !_adUnlockedEpisodes.contains(episode);

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _allowAllOrientations();

    _initializeVideo();
  }

  // =========================================================
  // ORIENTATION CHANGE LISTENER
  // =========================================================

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();

    if (!mounted) return;

    final views =
        WidgetsBinding.instance.platformDispatcher.views;

    if (views.isEmpty) return;

    final FlutterView view = views.first;

    final Size physicalSize =
        view.physicalSize;

    final double pixelRatio =
        view.devicePixelRatio;

    final Size size =
        physicalSize / pixelRatio;

    final bool isLandscape =
        size.width > size.height;

    // Prevent repeated calls
    if (_lastWasLandscape == isLandscape) {
      return;
    }

    _lastWasLandscape =
        isLandscape;

    WidgetsBinding.instance
        .addPostFrameCallback((_) async {
      if (!mounted) return;

      if (isLandscape) {
        await _enterLandscapeSystemUI();
      } else {
        await _enterPortraitSystemUI();
      }

      if (!mounted) return;

      setState(() {
        _showControls = true;
      });
    });
  }

  // =========================================================
  // ALLOW ORIENTATIONS
  // =========================================================

  Future<void> _allowAllOrientations() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  // =========================================================
  // LANDSCAPE SYSTEM UI
  // =========================================================

  Future<void> _enterLandscapeSystemUI() async {
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
  }

  // =========================================================
  // PORTRAIT SYSTEM UI
  // =========================================================

  Future<void> _enterPortraitSystemUI() async {
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );
  }

  // =========================================================
  // SET LANDSCAPE
  // =========================================================

  Future<void> _setLandscape() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );

    _lastWasLandscape = true;
  }

  // =========================================================
  // SET PORTRAIT
  // =========================================================

  Future<void> _setPortrait() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);

    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );

    _lastWasLandscape = false;
  }

  // =========================================================
  // INITIALIZE VIDEO
  // =========================================================

  Future<void> _initializeVideo() async {
    try {
      final String url =
      widget.videoUrl.trim();

      if (url.isEmpty) {
        throw Exception(
          'Video URL is empty.',
        );
      }

      final Uri uri =
      Uri.parse(url);

      if (!uri.hasScheme) {
        throw Exception(
          'Invalid video URL.',
        );
      }

      final VideoPlayerController controller =
      VideoPlayerController.networkUrl(
        uri,
      );

      _controller =
          controller;

      await controller.initialize();

      if (!mounted) return;

      controller.addListener(
        _videoListener,
      );

      setState(() {
        _initialized = true;
        _hasError = false;
      });

      // Start video automatically
      await controller.play();

    } catch (e) {
      debugPrint(
        'VIDEO PLAYER ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _hasError = true;
        _initialized = false;
      });
    }
  }

  // =========================================================
  // VIDEO LISTENER
  // =========================================================

  void _videoListener() {
    final VideoPlayerController? controller =
        _controller;

    if (controller == null) {
      return;
    }

    if (!controller.value.isInitialized) {
      return;
    }

    final Duration position =
        controller.value.position;

    final Duration duration =
        controller.value.duration;

    if (duration <= Duration.zero) {
      return;
    }

    // =======================================================
    // VIDEO COMPLETED
    // =======================================================

    if (position >= duration &&
        !controller.value.isPlaying) {

      if (!mounted) return;

      setState(() {
        _showControls = true;
      });
    }
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {

    WidgetsBinding.instance
        .removeObserver(this);

    final VideoPlayerController? controller =
        _controller;

    if (controller != null) {
      controller.removeListener(
        _videoListener,
      );

      controller.dispose();
    }

    // Always restore portrait
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);

    super.dispose();
  }

  // =========================================================
  // PLAY / PAUSE
  // =========================================================

  Future<void> _togglePlayPause() async {
    final VideoPlayerController? controller =
        _controller;

    if (!_initialized ||
        controller == null) {
      return;
    }

    try {

      if (controller.value.isPlaying) {

        await controller.pause();

      } else {

        // If video finished
        if (controller.value.position >=
            controller.value.duration) {

          await controller.seekTo(
            Duration.zero,
          );
        }

        await controller.play();
      }

      if (!mounted) return;

      setState(() {});

    } catch (e) {

      debugPrint(
        'Play/Pause Error: $e',
      );
    }
  }

  // =========================================================
  // DOUBLE TAP SEEK (+-10s)
  // =========================================================

  Future<void> _seekRelative({
    required bool forward,
  }) async {

    final VideoPlayerController? controller =
        _controller;

    if (controller == null || !_initialized) {
      return;
    }

    final Duration position =
        controller.value.position;

    final Duration duration =
        controller.value.duration;

    Duration target = forward
        ? position + const Duration(seconds: 10)
        : position - const Duration(seconds: 10);

    if (target < Duration.zero) {
      target = Duration.zero;
    }

    if (target > duration) {
      target = duration;
    }

    try {
      await controller.seekTo(target);

      // Seeking should resume playback, not leave it paused.
      if (!controller.value.isPlaying) {
        await controller.play();
      }
    } catch (e) {
      debugPrint('Seek Error: $e');
    }

    if (!mounted) return;

    setState(() {
      _showForwardIndicator = forward;
      _showBackwardIndicator = !forward;
    });

    Future.delayed(
      const Duration(milliseconds: 500),
          () {
        if (!mounted) return;

        setState(() {
          _showForwardIndicator = false;
          _showBackwardIndicator = false;
        });
      },
    );
  }

  // =========================================================
  // CONTROLS
  // =========================================================

  void _toggleControls() {

    if (!_initialized) {
      return;
    }

    setState(() {
      _showControls =
      !_showControls;
    });
  }

  // =========================================================
  // FULLSCREEN
  // =========================================================

  Future<void> _toggleFullscreen() async {

    final Orientation orientation =
    MediaQuery.orientationOf(
      context,
    );

    final bool isLandscape =
        orientation ==
            Orientation.landscape;

    if (isLandscape) {

      // ==========================================
      // LANDSCAPE -> PORTRAIT
      // ==========================================

      await _setPortrait();

      if (!mounted) return;

      setState(() {
        _showControls = true;
      });

    } else {

      // ==========================================
      // PORTRAIT -> LANDSCAPE
      // ==========================================

      await _setLandscape();

      if (!mounted) return;

      setState(() {
        _showControls = true;
      });
    }
  }

  // =========================================================
  // CLOSE PLAYER
  // =========================================================

  Future<void> _closePlayer() async {

    await _setPortrait();

    if (!mounted) return;

    Navigator.of(context).pop();
  }

  // =========================================================
  // SELECT EPISODE
  // =========================================================

  Future<void> _selectEpisode(
      int episode,
      BuildContext sheetContext,
      ) async {

    // Close bottom sheet first, then run the shared
    // locked/unlocked episode-change logic.

    if (_isLocked(episode)) {

      Navigator.of(
        sheetContext,
      ).pop();

      await Future.delayed(
        const Duration(
          milliseconds: 150,
        ),
      );

      await _changeEpisode(episode);

      return;
    }

    Navigator.of(
      sheetContext,
    ).pop();

    await _changeEpisode(episode);
  }

  // =========================================================
  // NEXT / PREVIOUS EPISODE
  // =========================================================

  Future<void> _nextEpisode() async {

    if (_selectedEpisode >= totalEpisodes) {
      return;
    }

    await _changeEpisode(
      _selectedEpisode + 1,
    );
  }

  Future<void> _previousEpisode() async {

    if (_selectedEpisode <= 0) {
      return;
    }

    await _changeEpisode(
      _selectedEpisode - 1,
    );
  }

  // =========================================================
  // CHANGE EPISODE (shared)
  // =========================================================

  Future<void> _changeEpisode(
      int episode,
      ) async {

    // =======================================================
    // LOCKED EPISODE
    // =======================================================

    if (_isLocked(episode)) {

      if (!mounted) return;

      _showUnlockDialog(episode);

      return;
    }

    // =======================================================
    // UNLOCKED EPISODE
    // =======================================================

    final VideoPlayerController? controller =
        _controller;

    if (controller == null ||
        !_initialized) {
      return;
    }

    try {

      setState(() {
        _isChangingEpisode = true;
      });

      // Update selected episode
      _selectedEpisode =
          episode;

      // =====================================================
      // EVERY EPISODE STARTS FROM 00:00
      // =====================================================

      await controller.pause();

      await controller.seekTo(
        Duration.zero,
      );

      await controller.play();

      if (!mounted) return;

      setState(() {
        _showControls = false;
        _isChangingEpisode = false;
      });

    } catch (e) {

      debugPrint(
        'Episode Start Error: $e',
      );

      if (!mounted) return;

      setState(() {
        _isChangingEpisode = false;
      });
    }
  }

  // =========================================================
  // UNLOCK DIALOG
  // =========================================================

  void _showUnlockDialog(
      int episode,
      ) {

    showDialog(
      context: context,

      barrierColor: Colors.black87,

      builder: (dialogContext) {

        return Dialog(
          backgroundColor:
          const Color(0xFF17171D),

          shape: RoundedRectangleBorder(
            borderRadius:
            BorderRadius.circular(18),
          ),

          child: Padding(
            padding:
            const EdgeInsets.fromLTRB(
              22, 26, 22, 18,
            ),

            child: Column(
              mainAxisSize:
              MainAxisSize.min,

              children: [

                const Icon(
                  Icons.lock_rounded,
                  color: yellow,
                  size: 36,
                ),

                const SizedBox(
                  height: 14,
                ),

                Text(
                  'Episode $episode is locked',

                  textAlign:
                  TextAlign.center,

                  style:
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight:
                    FontWeight.w700,
                  ),
                ),

                const SizedBox(
                  height: 8,
                ),

                const Text(
                  'Watch an ad to unlock this '
                      'episode, or cancel.',

                  textAlign:
                  TextAlign.center,

                  style:
                  TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(
                  height: 22,
                ),

                Row(
                  children: [

                    // ===========================================
                    // CANCEL
                    // ===========================================

                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(
                            dialogContext,
                          ).pop();
                        },

                        style:
                        OutlinedButton.styleFrom(
                          foregroundColor:
                          Colors.white,

                          side:
                          const BorderSide(
                            color:
                            Colors.white24,
                          ),

                          padding:
                          const EdgeInsets
                              .symmetric(
                            vertical: 12,
                          ),

                          shape:
                          RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius
                                .circular(
                              22,
                            ),
                          ),
                        ),

                        child: const Text(
                          'Cancel',
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    // ===========================================
                    // WATCH AD TO UNLOCK
                    // ===========================================

                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(
                            dialogContext,
                          ).pop();

                          // Show an interstitial, then unlock and
                          // play just this episode.
                          AdManager.instance.showInterstitial(() {
                            if (!mounted) return;

                            setState(() {
                              _adUnlockedEpisodes.add(episode);
                            });

                            _changeEpisode(episode);
                          });
                        },

                        style:
                        ElevatedButton.styleFrom(
                          backgroundColor:
                          yellow,

                          foregroundColor:
                          Colors.black,

                          elevation: 0,

                          padding:
                          const EdgeInsets
                              .symmetric(
                            vertical: 12,
                          ),

                          shape:
                          RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius
                                .circular(
                              22,
                            ),
                          ),
                        ),

                        child: const Text(
                          'Watch Ad',

                          style: TextStyle(
                            fontWeight:
                            FontWeight.w700,
                          ),
                        ),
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

  // =========================================================
  // EPISODES BOTTOM SHEET
  // =========================================================

  void _showEpisodes() {

    if (!_initialized) {
      return;
    }

    showModalBottomSheet(
      context: context,

      backgroundColor:
      Colors.transparent,

      isScrollControlled:
      true,

      enableDrag:
      true,

      builder:
          (BuildContext sheetContext) {

        final double screenHeight =
            MediaQuery.of(
              sheetContext,
            ).size.height;

        return SafeArea(
          top: false,

          child: Container(
            height:
            screenHeight * 0.48,

            decoration:
            const BoxDecoration(
              color: Colors.black,

              borderRadius:
              BorderRadius.only(
                topLeft:
                Radius.circular(22),
                topRight:
                Radius.circular(22),
              ),
            ),

            child: Column(
              children: [

                // =================================================
                // HANDLE
                // =================================================

                const SizedBox(
                  height: 10,
                ),

                Container(
                  width: 42,
                  height: 4,

                  decoration:
                  BoxDecoration(
                    color:
                    Colors.white30,

                    borderRadius:
                    BorderRadius.circular(
                      20,
                    ),
                  ),
                ),

                const SizedBox(
                  height: 14,
                ),

                // =================================================
                // HEADER
                // =================================================

                Padding(
                  padding:
                  const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),

                  child: Row(
                    children: [

                      // POSTER
                      _buildSmallPoster(
                        width: 38,
                        height: 48,
                      ),

                      const SizedBox(
                        width: 10,
                      ),

                      Expanded(
                        child: Text(
                          widget.title,

                          maxLines: 1,

                          overflow:
                          TextOverflow.ellipsis,

                          style:
                          const TextStyle(
                            color:
                            Colors.white,
                            fontSize:
                            13,
                            fontWeight:
                            FontWeight.w700,
                          ),
                        ),
                      ),

                      IconButton(
                        onPressed: () {

                          Navigator.of(
                            sheetContext,
                          ).pop();

                        },

                        icon:
                        const Icon(
                          Icons.close,
                          color:
                          Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height: 8,
                ),

                // =================================================
                // EPISODES TITLE
                // =================================================

                const Align(
                  alignment:
                  Alignment.centerLeft,

                  child: Padding(
                    padding:
                    EdgeInsets.symmetric(
                      horizontal: 16,
                    ),

                    child: Text(
                      'Episodes',

                      style:
                      TextStyle(
                        color:
                        Colors.white,
                        fontSize:
                        15,
                        fontWeight:
                        FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 12,
                ),

                // =================================================
                // EPISODE GRID
                // =================================================

                Expanded(
                  child:
                  GridView.builder(
                    padding:
                    const EdgeInsets
                        .symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),

                    itemCount:
                    totalEpisodes + 1,

                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount:
                      5,

                      crossAxisSpacing:
                      9,

                      mainAxisSpacing:
                      9,

                      childAspectRatio:
                      1.35,
                    ),

                    itemBuilder:
                        (
                        context,
                        index,
                        ) {

                      // index 0 = Trailer (unlocked), 1..totalEpisodes = episodes
                      final int episode =
                          index;

                      final bool locked =
                          _isLocked(episode);

                      final bool selected =
                          episode ==
                              _selectedEpisode;

                      return GestureDetector(
                        behavior:
                        HitTestBehavior
                            .opaque,

                        onTap: () {

                          _selectEpisode(
                            episode,
                            sheetContext,
                          );

                        },

                        child:
                        AnimatedContainer(
                          duration:
                          const Duration(
                            milliseconds:
                            180,
                          ),

                          decoration:
                          BoxDecoration(
                            color:
                            selected
                                ? purple
                                : darkCard,

                            borderRadius:
                            BorderRadius
                                .circular(
                              5,
                            ),

                            border:
                            selected
                                ? Border.all(
                              color:
                              const Color(
                                0xFF8D48FF,
                              ),
                              width:
                              1.2,
                            )
                                : null,
                          ),

                          child: Stack(
                            children: [

                              // =====================================
                              // EPISODE NUMBER
                              // =====================================

                              Center(
                                child:
                                Text(
                                  episode == 0
                                      ? 'Trailer'
                                      : '$episode',

                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,

                                  style:
                                  TextStyle(
                                    color:
                                    Colors.white,
                                    fontSize:
                                    episode == 0 ? 10.5 : 13,
                                    fontWeight:
                                    FontWeight.w600,
                                  ),
                                ),
                              ),

                              // =====================================
                              // LOCK ICON
                              // =====================================

                              if (locked)
                                const Positioned(
                                  top: 3,
                                  right: 3,

                                  child:
                                  Icon(
                                    Icons.lock_rounded,

                                    color:
                                    Color(
                                      0xFFFF00D4,
                                    ),

                                    size: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // =================================================
                // UNLOCK BUTTON
                // =================================================

                Padding(
                  padding:
                  const EdgeInsets
                      .fromLTRB(
                    12,
                    5,
                    12,
                    12,
                  ),

                  child: SizedBox(
                    width:
                    double.infinity,

                    height:
                    43,

                    child:
                    ElevatedButton(
                      onPressed: () {

                        Navigator.of(
                          sheetContext,
                        ).pop();

                        ScaffoldMessenger
                            .of(context)
                            .showSnackBar(
                          const SnackBar(
                            backgroundColor:
                            Color(
                              0xFF24242B,
                            ),

                            content:
                            Text(
                              'Zupee Plus unlock is coming soon.',

                              style:
                              TextStyle(
                                color:
                                Colors.white,
                              ),
                            ),
                          ),
                        );
                      },

                      style:
                      ElevatedButton
                          .styleFrom(
                        backgroundColor:
                        yellow,

                        foregroundColor:
                        Colors.black,

                        elevation:
                        0,

                        shape:
                        RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius
                              .circular(
                            24,
                          ),
                        ),
                      ),

                      child:
                      const Text(
                        'Unlock with Zupee Plus',

                        style:
                        TextStyle(
                          fontSize:
                          12,
                          fontWeight:
                          FontWeight.w700,
                        ),
                      ),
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

  // =========================================================
  // SMALL POSTER
  // =========================================================

  Widget _buildSmallPoster({
    required double width,
    required double height,
  }) {

    final String image =
    widget.posterUrl.trim();

    if (image.isEmpty) {

      return Container(
        width: width,
        height: height,

        decoration:
        BoxDecoration(
          color:
          Colors.white10,

          borderRadius:
          BorderRadius.circular(4),
        ),

        child:
        const Icon(
          Icons.movie_outlined,
          color:
          Colors.white54,
          size: 20,
        ),
      );
    }

    return ClipRRect(
      borderRadius:
      BorderRadius.circular(4),

      child:
      Image.network(
        image,

        width:
        width,

        height:
        height,

        fit:
        BoxFit.cover,

        errorBuilder:
            (
            context,
            error,
            stackTrace,
            ) {

          return Container(
            width:
            width,

            height:
            height,

            color:
            Colors.white10,

            alignment:
            Alignment.center,

            child:
            const Icon(
              Icons.movie_outlined,
              color:
              Colors.white54,
              size: 20,
            ),
          );
        },

        loadingBuilder:
            (
            context,
            child,
            progress,
            ) {

          if (progress == null) {
            return child;
          }

          return Container(
            width:
            width,

            height:
            height,

            color:
            Colors.white10,

            alignment:
            Alignment.center,

            child:
            const SizedBox(
              width: 18,
              height: 18,

              child:
              CircularProgressIndicator(
                strokeWidth: 2,
                color:
                Colors.white54,
              ),
            ),
          );
        },
      ),
    );
  }

  // =========================================================
  // FORMAT TIME
  // =========================================================

  String _formatDuration(
      Duration duration,
      ) {

    final int hours =
        duration.inHours;

    final int minutes =
    duration.inMinutes
        .remainder(60);

    final int seconds =
    duration.inSeconds
        .remainder(60);

    if (hours > 0) {

      return
        '${hours.toString().padLeft(2, '0')}:'
            '${minutes.toString().padLeft(2, '0')}:'
            '${seconds.toString().padLeft(2, '0')}';
    }

    return
      '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(
      BuildContext context,
      ) {

    final Orientation orientation =
    MediaQuery.orientationOf(
      context,
    );

    final bool isLandscape =
        orientation ==
            Orientation.landscape;

    return Scaffold(
      backgroundColor:
      Colors.black,

      body:
      isLandscape

      // =============================================
      // LANDSCAPE
      // NO SAFE AREA
      // SYSTEM BARS HIDDEN
      // =============================================

          ? _buildLandscapePlayer()

      // =============================================
      // PORTRAIT
      // =============================================

          : SafeArea(
        child:
        _buildPortraitPlayer(),
      ),
    );
  }

  // =========================================================
  // PORTRAIT
  // =========================================================

  Widget _buildPortraitPlayer() {

    return _buildPlayer(
      fullscreen: false,
    );
  }

  // =========================================================
  // LANDSCAPE
  // =========================================================

  Widget _buildLandscapePlayer() {

    return _buildPlayer(
      fullscreen: true,
    );
  }

  // =========================================================
  // MAIN PLAYER
  // =========================================================

  Widget _buildPlayer({
    required bool fullscreen,
  }) {

    // =======================================================
    // ERROR
    // =======================================================

    if (_hasError) {
      return _buildError();
    }

    // =======================================================
    // LOADING
    // =======================================================

    if (!_initialized ||
        _controller == null) {

      return const Center(
        child:
        CircularProgressIndicator(
          color:
          yellow,
        ),
      );
    }

    final VideoPlayerController controller =
    _controller!;

    final double videoWidth =
        controller.value.size.width;

    final double videoHeight =
        controller.value.size.height;

    // =======================================================
    // PLAYER
    // =======================================================

    return GestureDetector(
      behavior:
      HitTestBehavior.opaque,

      onTap:
      _toggleControls,

      onDoubleTapDown: (details) {
        _lastDoubleTapDx = details.localPosition.dx;
      },

      onDoubleTap: () {
        final double width =
            MediaQuery.sizeOf(context).width;

        final double dx =
            _lastDoubleTapDx ?? (width / 2);

        _seekRelative(forward: dx > width / 2);
      },

      child:
      Stack(
        fit:
        StackFit.expand,

        children: [

          // ===================================================
          // VIDEO
          // ===================================================

          Container(
            color:
            Colors.black,

            alignment:
            Alignment.center,

            child:
            FittedBox(
              fit:
              fullscreen
                  ? BoxFit.contain
                  : BoxFit.contain,

              child:
              SizedBox(
                width:
                videoWidth,

                height:
                videoHeight,

                child:
                VideoPlayer(
                  controller,
                ),
              ),
            ),
          ),

          // ===================================================
          // EPISODE LOADING
          // ===================================================

          if (_isChangingEpisode)
            Container(
              color:
              Colors.black26,

              alignment:
              Alignment.center,

              child:
              const CircularProgressIndicator(
                color:
                yellow,
              ),
            ),

          // ===================================================
          // SEEK INDICATORS (DOUBLE TAP +-10s)
          // ===================================================

          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width:
            MediaQuery.sizeOf(context).width / 2,

            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  duration:
                  const Duration(
                    milliseconds: 150,
                  ),

                  opacity:
                  _showBackwardIndicator
                      ? 1
                      : 0,

                  child: _seekBadge(
                    icon: Icons.replay_10_rounded,
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width:
            MediaQuery.sizeOf(context).width / 2,

            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  duration:
                  const Duration(
                    milliseconds: 150,
                  ),

                  opacity:
                  _showForwardIndicator
                      ? 1
                      : 0,

                  child: _seekBadge(
                    icon: Icons.forward_10_rounded,
                  ),
                ),
              ),
            ),
          ),

          // ===================================================
          // TOP GRADIENT
          // ===================================================

          if (_showControls)
            Positioned(
              top:
              0,

              left:
              0,

              right:
              0,

              child:
              Container(
                height:
                fullscreen
                    ? 95
                    : 105,

                decoration:
                const BoxDecoration(
                  gradient:
                  LinearGradient(
                    begin:
                    Alignment.topCenter,

                    end:
                    Alignment.bottomCenter,

                    colors: [
                      Colors.black87,
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

          // ===================================================
          // TOP BAR
          // ===================================================

          if (_showControls)
            _buildTopBar(
              fullscreen,
            ),

          // ===================================================
          // CENTER PLAY PAUSE + NEXT / PREVIOUS
          // ===================================================

          if (_showControls)
            Center(
              child:
              Row(
                mainAxisSize:
                MainAxisSize.min,

                children: [

                  // ===========================================
                  // PREVIOUS
                  // ===========================================

                  _sidePlaybackButton(
                    icon:
                    Icons.skip_previous_rounded,

                    onTap:
                    _previousEpisode,
                  ),

                  const SizedBox(
                    width: 22,
                  ),

                  // ===========================================
                  // PLAY / PAUSE
                  // ===========================================

                  GestureDetector(
                    behavior:
                    HitTestBehavior.opaque,

                    onTap:
                    _togglePlayPause,

                    child:
                    Container(
                      width:
                      68,

                      height:
                      68,

                      decoration:
                      BoxDecoration(
                        color:
                        Colors.white
                            .withOpacity(
                          0.22,
                        ),

                        shape:
                        BoxShape.circle,

                        border:
                        Border.all(
                          color:
                          Colors.white
                              .withOpacity(
                            0.35,
                          ),

                          width:
                          1,
                        ),
                      ),

                      child:
                      Icon(
                        controller
                            .value
                            .isPlaying
                            ? Icons.pause
                            : Icons.play_arrow,

                        color:
                        Colors.white,

                        size:
                        38,
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 22,
                  ),

                  // ===========================================
                  // NEXT
                  // ===========================================

                  _sidePlaybackButton(
                    icon:
                    Icons.skip_next_rounded,

                    onTap:
                    _nextEpisode,
                  ),
                ],
              ),
            ),

          // ===================================================
          // BOTTOM CONTROLS
          // ===================================================

          if (_showControls)
            Positioned(
              left:
              0,

              right:
              0,

              bottom:
              0,

              child:
              Container(
                padding:
                EdgeInsets.only(
                  left:
                  14,

                  right:
                  14,

                  bottom:
                  fullscreen
                      ? 8
                      : 5,

                  top:
                  45,
                ),

                decoration:
                const BoxDecoration(
                  gradient:
                  LinearGradient(
                    begin:
                    Alignment.bottomCenter,

                    end:
                    Alignment.topCenter,

                    colors: [
                      Colors.black87,
                      Colors.transparent,
                    ],
                  ),
                ),

                child:
                fullscreen
                    ? _buildFullscreenControls()
                    : _buildPortraitBottom(),
              ),
            ),
        ],
      ),
    );
  }

  // =========================================================
  // TOP BAR
  // =========================================================

  Widget _buildTopBar(
      bool fullscreen,
      ) {

    final Widget row =
    Row(
      children: [

        // ===================================================
        // BACK
        // ===================================================

        IconButton(
          onPressed:
          _closePlayer,

          icon:
          const Icon(
            Icons
                .arrow_back_ios_new_rounded,

            color:
            Colors.white,

            size:
            20,
          ),
        ),

        // ===================================================
        // TITLE
        // ===================================================

        Expanded(
          child:
          Text(
            fullscreen
                ? (_selectedEpisode == 0
                    ? 'Trailer'
                    : 'EP $_selectedEpisode')
                : widget.title,

            maxLines:
            1,

            overflow:
            TextOverflow.ellipsis,

            style:
            const TextStyle(
              color:
              Colors.white,

              fontSize:
              15,

              fontWeight:
              FontWeight.w600,
            ),
          ),
        ),

        // ===================================================
        // EPISODES
        // ===================================================

        if (!fullscreen)
          IconButton(
            onPressed:
            _showEpisodes,

            icon:
            const Icon(
              Icons.layers_rounded,

              color:
              Colors.white,

              size:
              22,
            ),
          ),
      ],
    );

    // Landscapeમાં SafeArea નહીં.
    if (fullscreen) {

      return Positioned(
        top:
        4,

        left:
        8,

        right:
        8,

        child:
        row,
      );
    }

    // Portraitમાં SafeArea.
    return Positioned(
      top:
      2,

      left:
      4,

      right:
      4,

      child:
      SafeArea(
        bottom:
        false,

        child:
        row,
      ),
    );
  }

  // =========================================================
  // NEXT / PREVIOUS BUTTON
  // =========================================================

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

        child: Icon(
          icon,
          color: Colors.white,
          size: 28,
        ),
      ),
    );
  }

  // =========================================================
  // SEEK BADGE
  // =========================================================

  Widget _seekBadge({
    required IconData icon,
  }) {

    return Container(
      width: 64,
      height: 64,

      decoration: BoxDecoration(
        shape: BoxShape.circle,

        color: Colors.black.withOpacity(0.45),
      ),

      child: Icon(
        icon,
        color: Colors.white,
        size: 34,
      ),
    );
  }

  // =========================================================
  // ERROR
  // =========================================================

  Widget _buildError() {

    return Center(
      child:
      Padding(
        padding:
        const EdgeInsets.all(25),

        child:
        Column(
          mainAxisAlignment:
          MainAxisAlignment.center,

          children: [

            const Icon(
              Icons
                  .error_outline_rounded,

              color:
              Colors.white70,

              size:
              55,
            ),

            const SizedBox(
              height:
              15,
            ),

            const Text(
              'Unable to play video',

              style:
              TextStyle(
                color:
                Colors.white,

                fontSize:
                18,

                fontWeight:
                FontWeight.w700,
              ),
            ),

            const SizedBox(
              height:
              8,
            ),

            const Text(
              'The video URL could not be played.',

              textAlign:
              TextAlign.center,

              style:
              TextStyle(
                color:
                Colors.white54,

                fontSize:
                13,
              ),
            ),

            const SizedBox(
              height:
              20,
            ),

            ElevatedButton(
              onPressed:
              _closePlayer,

              style:
              ElevatedButton.styleFrom(
                backgroundColor:
                yellow,

                foregroundColor:
                Colors.black,
              ),

              child:
              const Text(
                'Go Back',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PORTRAIT BOTTOM
  // =========================================================

  Widget _buildPortraitBottom() {

    final VideoPlayerController controller =
    _controller!;

    return Column(
      mainAxisSize:
      MainAxisSize.min,

      crossAxisAlignment:
      CrossAxisAlignment.start,

      children: [

        // =====================================================
        // MOVIE INFORMATION
        // =====================================================

        Row(
          crossAxisAlignment:
          CrossAxisAlignment.end,

          children: [

            // =================================================
            // POSTER
            // =================================================

            _buildSmallPoster(
              width:
              50,

              height:
              68,
            ),

            const SizedBox(
              width:
              10,
            ),

            // =================================================
            // TITLE + GENRES
            // =================================================

            Expanded(
              child:
              Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [

                  Text(
                    widget.title,

                    maxLines:
                    1,

                    overflow:
                    TextOverflow.ellipsis,

                    style:
                    const TextStyle(
                      color:
                      Colors.white,

                      fontSize:
                      15,

                      fontWeight:
                      FontWeight.w700,
                    ),
                  ),

                  const SizedBox(
                    height:
                    7,
                  ),

                  SingleChildScrollView(
                    scrollDirection:
                    Axis.horizontal,

                    child:
                    Row(
                      children: [

                        _genreChip(
                          'Thriller',
                        ),

                        _genreChip(
                          'Love After Marriage',
                        ),

                        _genreChip(
                          'Twisted',
                        ),

                        _genreChip(
                          'Dark Romance',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(
              width:
              8,
            ),

            // =================================================
            // EPISODES
            // =================================================

            GestureDetector(
              behavior:
              HitTestBehavior.opaque,

              onTap:
              _showEpisodes,

              child:
              Column(
                children: [

                  const Icon(
                    Icons.layers_rounded,

                    color:
                    Colors.white,

                    size:
                    27,
                  ),

                  const SizedBox(
                    height:
                    3,
                  ),

                  const Text(
                    'Episodes',

                    style:
                    TextStyle(
                      color:
                      Colors.white,

                      fontSize:
                      10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(
          height:
          8,
        ),

        // =====================================================
        // PROGRESS
        // =====================================================

        VideoProgressIndicator(
          controller,

          allowScrubbing:
          true,

          padding:
          const EdgeInsets.symmetric(
            vertical:
            4,
          ),

          colors:
          const VideoProgressColors(
            playedColor:
            Colors.white,

            bufferedColor:
            Colors.white38,

            backgroundColor:
            Colors.white24,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // FULLSCREEN CONTROLS
  // =========================================================

  Widget _buildFullscreenControls() {

    final VideoPlayerController controller =
    _controller!;

    return Column(
      mainAxisSize:
      MainAxisSize.min,

      children: [

        // =====================================================
        // PROGRESS
        // =====================================================

        VideoProgressIndicator(
          controller,

          allowScrubbing:
          true,

          padding:
          const EdgeInsets.symmetric(
            vertical:
            5,
          ),

          colors:
          const VideoProgressColors(
            playedColor:
            yellow,

            bufferedColor:
            Colors.white38,

            backgroundColor:
            Colors.white24,
          ),
        ),

        // =====================================================
        // CONTROL ROW
        // =====================================================

        Row(
          children: [

            // =================================================
            // PLAY PAUSE
            // =================================================

            IconButton(
              onPressed:
              _togglePlayPause,

              icon:
              Icon(
                controller
                    .value
                    .isPlaying
                    ? Icons.pause
                    : Icons.play_arrow,

                color:
                Colors.white,
              ),
            ),

            // =================================================
            // TIME
            // =================================================

            ValueListenableBuilder<
                VideoPlayerValue>(
              valueListenable:
              controller,

              builder:
                  (
                  context,
                  value,
                  child,
                  ) {

                return Text(
                  '${_formatDuration(value.position)}'
                      ' / '
                      '${_formatDuration(value.duration)}',

                  style:
                  const TextStyle(
                    color:
                    Colors.white,

                    fontSize:
                    12,
                  ),
                );
              },
            ),

            const Spacer(),

            // =================================================
            // EPISODES
            // =================================================

            IconButton(
              onPressed:
              _showEpisodes,

              icon:
              const Icon(
                Icons.layers_rounded,

                color:
                Colors.white,
              ),
            ),

            // =================================================
            // EXIT FULLSCREEN
            // =================================================

            IconButton(
              onPressed:
              _toggleFullscreen,

              icon:
              const Icon(
                Icons
                    .fullscreen_exit_rounded,

                color:
                Colors.white,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================
  // GENRE CHIP
  // =========================================================

  Widget _genreChip(
      String text,
      ) {

    return Container(
      margin:
      const EdgeInsets.only(
        right:
        5,
      ),

      padding:
      const EdgeInsets.symmetric(
        horizontal:
        7,

        vertical:
        4,
      ),

      decoration:
      BoxDecoration(
        color:
        Colors.white24,

        borderRadius:
        BorderRadius.circular(
          4,
        ),
      ),

      child:
      Text(
        text,

        style:
        const TextStyle(
          color:
          Colors.white,

          fontSize:
          8,

          fontWeight:
          FontWeight.w500,
        ),
      ),
    );
  }
}