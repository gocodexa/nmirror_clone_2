import 'dart:async';

import 'package:flutter/material.dart';
import '../studio/studio_video_player_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ads/ad_manager.dart';
import '../ads/native_ad_widget.dart';
import 'studio_api.dart';
import 'studio_detail_screen.dart';
import 'studio_model.dart';
import 'studio_see_all_screen.dart';

class StudioScreen extends StatefulWidget {
  final String language;

  const StudioScreen({super.key, required this.language});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  // =========================================================
  // COLORS
  // =========================================================

  static const Color bg = Color(0xFF08090D);

  static const Color purple = Color(0xFF5715C8);

  static const Color yellow = Color(0xFFFFE000);

  static const Color white = Colors.white;

  static const Color grey = Color(0xFF9B9BA5);

  // =========================================================
  // DATA
  // =========================================================

  bool loading = true;

  String? error;

  List<StudioContent> allContent = [];

  List<StudioContent> continueWatching = [];

  List<StudioContent> featured = [];

  List<StudioContent> justLaunched = [];

  List<StudioContent> topCharts = [];

  List<StudioContent> trending = [];

  List<StudioContent> hindiSpecial = [];

  List<StudioContent> unlimitedDrama = [];

  final PageController _heroController = PageController(viewportFraction: 1.0);

  Timer? _heroTimer;

  int _heroIndex = 0;

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    _loadStudio();
  }

  // =========================================================
  // LOAD
  // =========================================================
  Future<void> _loadStudio() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      final List<StudioContent> result = await StudioApi.getStudioContent(
        type: 'hitv',
      );

      if (!mounted) return;

      setState(() {
        allContent = result;

        _prepareSections();
      });

      await _loadContinueWatching();

      _startHeroSlider();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
      });
    } finally {
      if (!mounted) return;

      setState(() {
        loading = false;
      });
    }
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _heroController.dispose();

    super.dispose();
  }

  void _startHeroSlider() {
    _heroTimer?.cancel();

    if (featured.length <= 1) {
      return;
    }

    _heroTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      if (!mounted || !_heroController.hasClients || featured.isEmpty) {
        return;
      }

      final int nextIndex = (_heroIndex + 1) % featured.length;

      try {
        await _heroController.animateToPage(
          nextIndex,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      } catch (_) {}
    });
  }

  // =========================================================
  // SECTION PREPARATION
  // =========================================================
  void _prepareSections() {
    if (allContent.isEmpty) {
      featured = [];
      justLaunched = [];
      topCharts = [];
      trending = [];
      hindiSpecial = [];
      unlimitedDrama = [];
      return;
    }

    // =====================================================
    // HERO
    // All API items can be used in hero carousel
    // =====================================================

    featured = List<StudioContent>.from(allContent);

    // =====================================================
    // API SECTIONS
    // =====================================================

    justLaunched = allContent
        .where((item) => item.category?.toLowerCase() == 'movies')
        .toList();

    topCharts = allContent
        .where((item) => item.category?.toLowerCase() == 'classic movies')
        .toList();

    trending = allContent
        .where((item) => item.category?.toLowerCase() == 'anime')
        .toList();

    hindiSpecial = allContent
        .where((item) => item.category?.toLowerCase() == 'k-drama')
        .toList();

    unlimitedDrama = allContent
        .where((item) => item.category?.toLowerCase() == 'western tv')
        .toList();
  }

  List<StudioContent> _filterSection(String section) {
    return allContent.where((item) {
      final value = item.category?.toLowerCase();

      return value == section.toLowerCase();
    }).toList();
  }

  // =========================================================
  // CONTINUE WATCHING
  // =========================================================

  Future<void> _loadContinueWatching() async {
    final prefs = await SharedPreferences.getInstance();

    final ids = prefs.getStringList('studio_continue_watching') ?? [];

    if (!mounted) return;

    final List<StudioContent> result = [];

    for (final id in ids) {
      try {
        final item = allContent.firstWhere((element) => element.id == id);

        result.add(item);
      } catch (_) {}
    }

    setState(() {
      continueWatching = result;
    });
  }

  // =========================================================
  // SAVE WATCHED
  // =========================================================

  Future<void> _saveContinueWatching(StudioContent content) async {
    final prefs = await SharedPreferences.getInstance();

    List<String> ids = prefs.getStringList('studio_continue_watching') ?? [];

    ids.remove(content.id);

    ids.insert(0, content.id);

    // Keep latest 10
    if (ids.length > 10) {
      ids = ids.take(10).toList();
    }

    await prefs.setStringList('studio_continue_watching', ids);

    await _loadContinueWatching();
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,

      body: SafeArea(
        bottom: false,

        child: loading
            ? _buildLoading()
            : error != null
            ? _buildError()
            : _buildContent(),
      ),
    );
  }

  // =========================================================
  // LOADING
  // =========================================================

  Widget _buildLoading() {
    return const Center(child: CircularProgressIndicator(color: yellow));
  }

  // =========================================================
  // ERROR
  // =========================================================

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: Colors.white54,
              size: 55,
            ),

            const SizedBox(height: 15),

            const Text(
              'Unable to load Studio',
              style: TextStyle(
                color: white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              error ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(color: grey, fontSize: 12),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _loadStudio,

              style: ElevatedButton.styleFrom(
                backgroundColor: yellow,
                foregroundColor: Colors.black,
              ),

              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // MAIN CONTENT
  // =========================================================

  Widget _buildContent() {
    return RefreshIndicator(
      color: purple,

      onRefresh: _loadStudio,

      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),

        // A single lazy SliverList (instead of many standalone
        // SliverToBoxAdapters) so sections — most of all the
        // NativeAdWidget slots — only build once they scroll
        // near the viewport, instead of every section and ad on
        // the whole feed being created up front.
        slivers: [
          SliverList(
            delegate: SliverChildListDelegate(<Widget>[
              // =================================================
              // TOP BAR
              // =================================================
              _buildTopBar(),

              // =================================================
              // HERO
              // =================================================
              if (featured.isNotEmpty) _buildHeroSlider(),

              // =================================================
              // CONTINUE WATCHING
              // =================================================
              if (continueWatching.isNotEmpty)
                _buildSection(
                  title: 'Continue Watching 🍿',
                  items: continueWatching,
                  onSeeAll: () =>
                      _openSeeAll('Continue Watching 🍿', continueWatching),
                ),

              // =================================================
              // MOVIES
              // =================================================
              if (justLaunched.isNotEmpty)
                _buildSection(
                  title: 'Movies 🎬',
                  items: justLaunched,
                  onSeeAll: () => _openSeeAll('Movies 🎬', justLaunched),
                ),

              // NATIVE AD (below Movies)
              if (justLaunched.isNotEmpty) _studioNativeAdInline('studio_ad_1'),

              // =================================================
              // CLASSIC MOVIES
              // =================================================
              if (topCharts.isNotEmpty)
                _buildSection(
                  title: 'Classic Movies 🏆',
                  items: topCharts,
                  onSeeAll: () => _openSeeAll('Classic Movies 🏆', topCharts),
                ),

              // =================================================
              // ANIME
              // =================================================
              if (trending.isNotEmpty)
                _buildSection(
                  title: 'Anime ⚡',
                  items: trending,
                  onSeeAll: () => _openSeeAll('Anime ⚡', trending),
                ),

              // =================================================
              // K-DRAMA
              // =================================================
              if (hindiSpecial.isNotEmpty)
                _buildSection(
                  title: 'K-Drama ❤️',
                  items: hindiSpecial,
                  onSeeAll: () => _openSeeAll('K-Drama ❤️', hindiSpecial),
                ),

              // NATIVE AD (below K-Drama)
              if (hindiSpecial.isNotEmpty) _studioNativeAdInline('studio_ad_2'),

              // =================================================
              // WESTERN TV
              // =================================================
              if (unlimitedDrama.isNotEmpty)
                _buildSection(
                  title: 'Western TV 🤠',
                  items: unlimitedDrama,
                  onSeeAll: () => _openSeeAll('Western TV 🤠', unlimitedDrama),
                ),

              // =================================================
              // TOP CHARTS
              // =================================================
              if (topCharts.isNotEmpty) _buildTopCharts(),

              // =================================================
              // TRENDING
              // =================================================
              if (trending.isNotEmpty)
                _buildSection(
                  title: 'Trending Now 📈',
                  items: trending,
                  onSeeAll: () => _openSeeAll('Trending Now 📈', trending),
                ),

              // =================================================
              // HINDI SPECIAL
              // =================================================
              if (hindiSpecial.isNotEmpty)
                _buildSection(
                  title: 'Hindi Special ❤️',
                  items: hindiSpecial,
                  onSeeAll: () => _openSeeAll('Hindi Special ❤️', hindiSpecial),
                ),

              // NATIVE AD (below Hindi Special)
              if (hindiSpecial.isNotEmpty) _studioNativeAdInline('studio_ad_3'),

              // =================================================
              // UNLIMITED DRAMA
              // =================================================
              if (unlimitedDrama.isNotEmpty)
                _buildSection(
                  title: 'Unlimited Drama 🎬',
                  items: unlimitedDrama,
                  posterWidth: 184,
                  onSeeAll: () =>
                      _openSeeAll('Unlimited Drama 🎬', unlimitedDrama),
                ),

              const SizedBox(height: 40),
            ]),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // NATIVE AD SLOT (same lazy-loading native ad as the home screen)
  // =========================================================

  Widget _studioNativeAdInline(String cacheKey) {
    return NativeAdWidget(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
      // Studio is a dark screen: always the dark ad layout.
      forceDark: true,
      cacheKey: cacheKey,
    );
  }

  Widget _buildHeroSlider() {
    if (featured.isEmpty) {
      return const SizedBox.shrink();
    }

    final int dotCount = featured.length > 7 ? 7 : featured.length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),

      height: 470,

      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
      ),

      clipBehavior: Clip.hardEdge,

      child: Stack(
        clipBehavior: Clip.hardEdge,

        children: [
          // =====================================================
          // HERO SLIDER
          // =====================================================
          Positioned.fill(
            child: PageView.builder(
              controller: _heroController,

              itemCount: featured.length,

              physics: const BouncingScrollPhysics(),

              pageSnapping: true,

              clipBehavior: Clip.hardEdge,

              onPageChanged: (index) {
                if (!mounted) return;

                setState(() {
                  _heroIndex = index;
                });
              },

              itemBuilder: (BuildContext context, int index) {
                return SizedBox(
                  width: double.infinity,
                  height: double.infinity,

                  child: _buildHero(featured[index]),
                );
              },
            ),
          ),

          // =====================================================
          // DOT INDICATOR
          // =====================================================
          if (dotCount > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,

              child: IgnorePointer(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,

                  children: List.generate(dotCount, (index) {
                    final int activeDot = _heroIndex % dotCount;

                    final bool isActive = activeDot == index;

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),

                      curve: Curves.easeInOut,

                      margin: const EdgeInsets.symmetric(horizontal: 3),

                      width: isActive ? 20 : 6,

                      height: 5,

                      decoration: BoxDecoration(
                        color: isActive ? yellow : Colors.white38,

                        borderRadius: BorderRadius.circular(20),
                      ),
                    );
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =========================================================
  // TOP BAR
  // =========================================================

  Widget _buildTopBar() {
    return Container(
      height: 58,

      padding: const EdgeInsets.symmetric(horizontal: 18),

      color: bg,

      child: const Align(
        alignment: Alignment.centerLeft,

        child: Text(
          'N-mirror',

          style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
  // =========================================================
  // HERO
  // =========================================================

  Widget _buildHero(StudioContent content) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,

      onTap: () {
        _openDetail(content);
      },

      child: Stack(
        fit: StackFit.expand,

        children: [
          // =====================================================
          // FULL IMAGE
          // =====================================================
          Container(
            color: Colors.black,

            alignment: Alignment.center,

            child: CachedNetworkImageWidget(
              imageUrl: content.poster,

              // IMPORTANT:
              // contain = image ઉપરથી/નીચેથી crop નહીં થાય
              fit: BoxFit.contain,
            ),
          ),

          // =====================================================
          // DARK GRADIENT
          // =====================================================
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,

                    end: Alignment.bottomCenter,

                    colors: [
                      Colors.transparent,

                      Colors.transparent,

                      Colors.black.withOpacity(0.20),

                      Colors.black.withOpacity(0.96),
                    ],

                    stops: const [0.0, 0.35, 0.62, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // =====================================================
          // HERO CONTENT
          // =====================================================
          Positioned(
            left: 18,
            right: 18,
            bottom: 28,

            child: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // =================================================
                // TYPE
                // =================================================
                if (content.type != null && content.type!.trim().isNotEmpty)
                  Text(
                    content.type!.toUpperCase(),

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      color: yellow,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),

                const SizedBox(height: 4),

                // =================================================
                // TITLE
                // =================================================
                Text(
                  content.title,

                  maxLines: 2,

                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    color: Colors.white,

                    fontSize: 25,

                    fontWeight: FontWeight.w900,

                    height: 1.05,
                  ),
                ),

                const SizedBox(height: 7),

                // =================================================
                // META
                // =================================================
                _heroMeta(content),

                // =================================================
                // DESCRIPTION
                // =================================================
                if (content.description != null &&
                    content.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),

                  Text(
                    content.description!,

                    maxLines: 2,

                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      color: Colors.white70,

                      fontSize: 11,

                      height: 1.3,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // =================================================
                // WATCH NOW
                // =================================================
                SizedBox(
                  width: 150,
                  height: 42,

                  child: Material(
                    color: Colors.transparent,

                    child: ElevatedButton(
                      onPressed: () {
                        // Dedicated interstitial on every Watch Now tap.
                        AdManager.instance.showInterstitial(() {
                          if (!mounted) return;
                          _openContent(content);
                        });
                      },

                      style: ElevatedButton.styleFrom(
                        backgroundColor: yellow,

                        foregroundColor: Colors.black,

                        elevation: 0,

                        shadowColor: Colors.transparent,

                        padding: EdgeInsets.zero,

                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),

                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,

                        mainAxisSize: MainAxisSize.max,

                        children: [
                          Icon(Icons.play_arrow_rounded, size: 22),

                          SizedBox(width: 5),

                          Text(
                            'Watch Now',

                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroMeta(StudioContent item) {
    final List<String> meta = [];

    if (item.year != null) {
      meta.add(item.year.toString());
    }

    if (item.country != null && item.country!.isNotEmpty) {
      meta.add(item.country!);
    }

    if (item.rating != null) {
      meta.add('⭐ ${item.rating!.toStringAsFixed(1)}');
    }

    if (item.genres.isNotEmpty) {
      meta.add(item.genres.take(2).join(' • '));
    }

    return Text(
      meta.join('  •  '),

      maxLines: 1,

      overflow: TextOverflow.ellipsis,

      style: const TextStyle(
        color: Colors.white70,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  // =========================================================
  // NORMAL SECTION
  // =========================================================

  Widget _buildSection({
    required String title,
    required List<StudioContent> items,
    double posterWidth = 137,
    VoidCallback? onSeeAll,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),

            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                if (onSeeAll != null)
                  GestureDetector(
                    onTap: onSeeAll,

                    child: const Padding(
                      padding: EdgeInsets.all(4),

                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: posterWidth * 1.40,

            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 22),

              scrollDirection: Axis.horizontal,

              physics: const BouncingScrollPhysics(),

              itemCount: items.length,

              separatorBuilder: (_, __) => const SizedBox(width: 12),

              itemBuilder: (context, index) {
                return _posterCard(items[index], width: posterWidth);
              },
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // JUST LAUNCHED
  // =========================================================

  Widget _buildLargeSection({
    required String title,
    required List<StudioContent> items,
    String? badge,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 24),

      padding: const EdgeInsets.only(top: 24, bottom: 25),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF180020), Color(0xFF06040A), Color(0xFF391064)],
        ),

        borderRadius: BorderRadius.circular(22),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),

            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(height: 14),

          SizedBox(
            height: 330,

            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14),

              scrollDirection: Axis.horizontal,

              itemCount: items.length,

              separatorBuilder: (_, __) => const SizedBox(width: 14),

              itemBuilder: (context, index) {
                return _largePosterCard(items[index], badge: badge);
              },
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TOP CHARTS
  // =========================================================

  Widget _buildTopCharts() {
    if (topCharts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 22),

      padding: const EdgeInsets.only(top: 24, bottom: 25),

      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF100020), Color(0xFF32106E), Color(0xFF17002E)],
        ),

        borderRadius: BorderRadius.only(
          topRight: Radius.circular(55),
          bottomLeft: Radius.circular(55),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // =====================================================
          // TITLE
          // =====================================================
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 22),

            child: Text(
              'Top Charts 🏆',

              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(height: 15),

          // =====================================================
          // CHART LIST
          // =====================================================
          SizedBox(
            height: 365,

            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),

              scrollDirection: Axis.horizontal,

              physics: const BouncingScrollPhysics(),

              itemCount: topCharts.length,

              itemBuilder: (context, index) {
                final StudioContent item = topCharts[index];

                return SizedBox(
                  width: 225,

                  child: Stack(
                    clipBehavior: Clip.none,

                    children: [
                      // =================================================
                      // POSTER
                      // =================================================
                      Positioned(
                        left: 42,
                        top: 0,
                        bottom: 0,
                        right: 0,

                        child: _posterCard(item, width: 185),
                      ),

                      // =================================================
                      // RANKING NUMBER
                      // IMPORTANT:
                      // This is AFTER poster, so it stays ABOVE poster.
                      // =================================================
                      Positioned(
                        left: 0,
                        bottom: 0,

                        child: IgnorePointer(
                          child: Text(
                            '${index + 1}',

                            style: TextStyle(
                              fontSize: 145,

                              fontWeight: FontWeight.w900,

                              height: 0.82,

                              foreground: Paint()
                                ..style = PaintingStyle.stroke
                                ..strokeWidth = 2.5
                                ..color = const Color(0xFF9A46F4),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // LARGE POSTER
  // =========================================================

  Widget _largePosterCard(StudioContent content, {String? badge}) {
    return GestureDetector(
      onTap: () {
        _openDetail(content);
      },

      child: SizedBox(
        width: 185,

        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),

              child: CachedNetworkImageWidget(
                imageUrl: content.poster,

                width: 185,
                height: 310,

                fit: BoxFit.cover,
              ),
            ),

            if (badge != null)
              Positioned(
                top: 0,
                left: 0,

                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),

                  decoration: const BoxDecoration(
                    color: Color(0xFF5314C7),

                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    ),
                  ),

                  child: Text(
                    badge,

                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,

              child: Container(
                height: 55,

                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(0.9)],
                  ),
                ),
              ),
            ),

            if (content.views.isNotEmpty)
              Positioned(
                right: 8,
                bottom: 7,

                child: _viewsWidget(content.views),
              ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // POSTER CARD
  // =========================================================

  Widget _posterCard(StudioContent content, {required double width}) {
    final double height = width * 1.40;

    return GestureDetector(
      onTap: () {
        _openDetail(content);
      },

      child: SizedBox(
        width: width,
        height: height,

        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),

          child: Stack(
            fit: StackFit.expand,

            children: [
              CachedNetworkImageWidget(
                imageUrl: content.poster,

                fit: BoxFit.cover,
              ),

              Positioned(
                left: 0,
                right: 0,
                bottom: 0,

                child: Container(
                  height: 52,

                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.9),
                      ],
                    ),
                  ),
                ),
              ),

              if (content.views.isNotEmpty)
                Positioned(
                  right: 7,
                  bottom: 7,

                  child: _viewsWidget(content.views),
                ),

              if (content.badge != null)
                Positioned(
                  top: 0,
                  left: 0,

                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),

                    color: const Color(0xFF5314C7),

                    child: Text(
                      content.badge!,

                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // VIEWS
  // =========================================================

  Widget _viewsWidget(String views) {
    return Row(
      mainAxisSize: MainAxisSize.min,

      children: [
        const Icon(Icons.visibility_outlined, color: Colors.white, size: 14),

        const SizedBox(width: 4),

        Text(
          _formatViews(views),

          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // META
  // =========================================================

  String _metaText(StudioContent item) {
    final List<String> data = [];

    if (item.genre != null) {
      data.add(item.genre!);
    }

    if (item.category != null) {
      data.add(item.category!);
    }

    if (item.views.isNotEmpty) {
      data.add('◉ ${_formatViews(item.views)}');
    }

    return data.join(' | ');
  }

  // =========================================================
  // FORMAT VIEWS
  // =========================================================

  String _formatViews(String value) {
    if (value.isEmpty) return '';

    final num? number = num.tryParse(
      value.replaceAll(',', '').replaceAll('M', '').trim(),
    );

    if (number == null) {
      return value;
    }

    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    }

    if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }

    return number.toString();
  }

  // =========================================================
  // OPEN CONTENT
  // =========================================================

  // =========================================================
  // OPEN CONTENT INSIDE APP
  // =========================================================
  Future<void> _openContent(StudioContent content) async {
    await _saveContinueWatching(content);

    if (!mounted) return;

    if (content.watchUrl == null || content.watchUrl!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${content.title} - video coming soon')),
      );

      return;
    }

    // No extra click-counter ad here — callers (Watch Now, Detail's
    // Play) already show their own dedicated interstitial first.
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudioVideoPlayerScreen(
          videoUrl: content.watchUrl!,
          title: content.title,
          posterUrl: content.poster,
        ),
      ),
    );
  }

  // =========================================================
  // CLICK COUNTER — every 3rd click (open / see all / play)
  // shows an interstitial before the action runs.
  // =========================================================

  void _onStudioClick(VoidCallback action) {
    AdManager.instance.onHomeClick(() {
      if (!mounted) return;
      action();
    });
  }

  // =========================================================
  // SEE ALL
  // =========================================================

  void _openSeeAll(String title, List<StudioContent> items) {
    _onStudioClick(() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => StudioSeeAllScreen(
            title: title,
            items: items,
            onTap: _openDetail,
          ),
        ),
      );
    });
  }

  // =========================================================
  // OPEN DETAIL
  // =========================================================

  void _openDetail(StudioContent content) {
    _onStudioClick(() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => StudioDetailScreen(
            content: content,
            allContent: allContent,
            onPlay: _openContent,
          ),
        ),
      );
    });
  }
}

// =============================================================
// NETWORK IMAGE WIDGET
// =============================================================

class CachedNetworkImageWidget extends StatelessWidget {
  final String imageUrl;

  final double? width;

  final double? height;

  final BoxFit fit;

  const CachedNetworkImageWidget({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        width: width,
        height: height,

        color: const Color(0xFF18191E),

        child: const Icon(
          Icons.movie_outlined,
          color: Colors.white38,
          size: 35,
        ),
      );
    }

    final double dpr = MediaQuery.of(context).devicePixelRatio;

    return Image.network(
      imageUrl,

      width: width,
      height: height,

      fit: fit,

      // Decode network posters near their actual display size — grid
      // thumbnails don't need a full-resolution poster decoded.
      cacheWidth: width == null ? null : (width! * dpr).round(),
      cacheHeight: height == null ? null : (height! * dpr).round(),

      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: width,
          height: height,

          color: const Color(0xFF18191E),

          alignment: Alignment.center,

          child: const Icon(
            Icons.broken_image_outlined,
            color: Colors.white38,
            size: 35,
          ),
        );
      },

      loadingBuilder: (context, child, progress) {
        if (progress == null) {
          return child;
        }

        return Container(
          width: width,
          height: height,

          color: const Color(0xFF18191E),

          alignment: Alignment.center,

          child: const SizedBox(
            width: 22,
            height: 22,

            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white54,
            ),
          ),
        );
      },
    );
  }
}
