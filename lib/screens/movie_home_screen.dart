import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ads/ad_manager.dart';
import '../ads/banner_ad_widget.dart';
import '../ads/interstitial_ad_widget.dart';
import '../ads/native_ad_widget.dart';
import '../core/constant.dart';
import '../models/model_movie.dart';
import '../models/movie_data.dart';
import '../repository/data_provider.dart';
import '../repository/launcher_helper.dart';
import '../widgets/app_search_bar.dart';
import '../widgets/categories_section.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/top_nav_bar.dart';
import 'me_screen.dart';
import 'movie_video_play.dart'; // PlayScreen (now built on the Studio player)
import 'novel_screen.dart';
import 'shorts_screen.dart';

class MovieHomeScreen extends StatefulWidget {
  const MovieHomeScreen({super.key});

  @override
  State<MovieHomeScreen> createState() => _MovieHomeScreenState();
}

class _MovieHomeScreenState extends State<MovieHomeScreen> {
  // ── Colors (same palette as the old home / play screen) ──────────────────
  static const Color _bg = Color(0xFF111216);
  static const Color _card = Color(0xFF1E2028);
  static const Color _green = Color(0xFF00D26A);
  static const Color _grey = Color(0xFF8E8E93);

  static const String _watchedKey = 'home_continue_watching';
  static const int _previewCount = 10;
  static const int _heroMax = 10;

  /// A new native ad after every N horizontal sections in the home feed.
  static const int _adEverySections = 4;

  int _selectedTopTabIndex = !SampleData.topTabs.contains('Trending')
      ? 0
      : SampleData.topTabs.indexOf('Trending');
  int _selectedBottomNavIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _selectedGenre = 'All';

  // Search
  Timer? _debounce;
  String _searchQuery = '';

  // Hero slider
  final PageController _heroController = PageController();
  Timer? _heroTimer;
  int _heroIndex = 0;
  int _heroCount = 0; // updated while building

  // Continue watching (stored by title)
  List<String> _watched = [];

  List<Hitv> _preview(List<Hitv> items) =>
      items.length > _previewCount ? items.sublist(0, _previewCount) : items;

  // ---------------------------------------------------------------------------
  // LIFECYCLE
  // ---------------------------------------------------------------------------
  Future<void> _initAds() async {
    await AdManager.instance.showSplashAppOpen(
      onDone: () async {},
      timeout: const Duration(seconds: 5),
    );
  }

  @override
  void initState() {
    super.initState();
    //_initAds();
    _searchController.addListener(_onSearchTextChanged);
    _loadWatched();
    _startHeroTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HitvProvider>().fetchHitv();
      //_requestHomePermissions();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _heroTimer?.cancel();
    _heroController.dispose();
    _searchController.removeListener(_onSearchTextChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _startHeroTimer() {
    _heroTimer?.cancel();
    _heroTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      if (!mounted ||
          _selectedBottomNavIndex != 0 ||
          _searchQuery.isNotEmpty ||
          _heroCount <= 1 ||
          !_heroController.hasClients) {
        return;
      }
      final next = (_heroIndex + 1) % _heroCount;
      try {
        await _heroController.animateToPage(
          next,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      } catch (_) {}
    });
  }

  // ---------------------------------------------------------------------------
  // CONTINUE WATCHING
  // ---------------------------------------------------------------------------
  Future<void> _loadWatched() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _watched = prefs.getStringList(_watchedKey) ?? []);
  }

  Future<void> _saveWatched(Hitv h) async {
    final key = h.title ?? '';
    if (key.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_watchedKey) ?? [];
    ids.remove(key);
    ids.insert(0, key);
    final trimmed = ids.take(10).toList();
    await prefs.setStringList(_watchedKey, trimmed);
    if (!mounted) return;
    setState(() => _watched = trimmed);
  }

  // ---------------------------------------------------------------------------
  // SEARCH
  // ---------------------------------------------------------------------------
  void _onSearchTextChanged() {
    _debounce?.cancel();
    final text = _searchController.text.trim();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || text == _searchQuery) return;
      setState(() => _searchQuery = text);
    });
  }

  void _applySearchNow(String q) {
    _debounce?.cancel();
    setState(() => _searchQuery = q.trim());
    FocusScope.of(context).unfocus();
  }

  // ---------------------------------------------------------------------------
  // NAVIGATION
  // ---------------------------------------------------------------------------
  void _openPlayScreen(Hitv hitv) {
    final list = context.read<HitvProvider>().hitvList;
    _saveWatched(hitv);
    // Counts the click; every 3rd video click shows an interstitial first.
    PlayScreen.open(context, hitv, list);
  }

  void _openSeeAll(String title, List<Hitv> items) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _HitvSeeAllScreen(
          title: title,
          items: items,
          onTap: _openPlayScreen,
        ),
      ),
    );
  }

  VoidCallback? _seeAll(String title, List<Hitv> items) {
    if (items.length <= _previewCount) return null;
    return () => _openSeeAll(title, items);
  }

  Future<bool> _confirmExit() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Exit app?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to close the app?',
            style: TextStyle(color: _grey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No', style: TextStyle(color: _grey)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes',
                style: TextStyle(color: _green, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _handleBack() async {
    if (_selectedBottomNavIndex != 0) {
      setState(() => _selectedBottomNavIndex = 0);
      return;
    }
    if (await _confirmExit()) SystemNavigator.pop();
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF14151B),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _selectedBottomNavIndex,
            children: [
              _buildHomeTab(),
              // NovelHub -> _openPlayScreen -> PlayScreen (Studio player)
              Consumer<HitvProvider>(
                builder: (context, provider, _) => NovelHubScreen(
                  hitvList: provider.hindiNovelList,
                  onItemTap: (hitv) => _openPlayScreen(hitv),
                ),
              ),
              ShortsScreen(isActive: _selectedBottomNavIndex == 2),
              const MeScreen(),
            ],
          ),
        ),
        bottomNavigationBar: CustomBottomNavBar(
          currentIndex: _selectedBottomNavIndex,
          onIndexChanged: (index) {
            if (index < 0 || index >= 4) return;
            if (index != _selectedBottomNavIndex) {
              InterstitialAdWidget.onTabChanged();
            }
            setState(() => _selectedBottomNavIndex = index);
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HOME TAB
  // ---------------------------------------------------------------------------
  Widget _buildHomeTab() {
    final isSearching = _searchQuery.isNotEmpty;

    return Column(
      children: [
        AppSearchBar(onSearch: _applySearchNow, controller: _searchController),
        if (!isSearching) ...[
          TopNavBar(
            tabs: SampleData.topTabs,
            selectedIndex: _selectedTopTabIndex,
            onTabSelected: (i) {
              if (i != _selectedTopTabIndex) InterstitialAdWidget.onTabChanged();
              setState(() {
                _selectedTopTabIndex = i;
                _selectedGenre = 'All';
                _heroIndex = 0;
              });
            },
          ),
          const SizedBox(height: 4),
        ],
        Expanded(
          child: Consumer<HitvProvider>(
            builder: (context, provider, _) {
              return switch (provider.status) {
                ApiStatus.initial => const SizedBox.shrink(),
                ApiStatus.loading => _buildLoadingState(),
                ApiStatus.error => _buildErrorState(provider),
                ApiStatus.success => isSearching
                    ? _buildSearchResults(provider)
                    : _buildSuccessContent(provider),
              };
            },
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SEARCH RESULTS
  // ---------------------------------------------------------------------------
  Widget _buildSearchResults(HitvProvider provider) {
    final results = provider.search(_searchQuery);

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded, color: _grey, size: 56),
              const SizedBox(height: 14),
              Text(
                'No results for "$_searchQuery"',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text('Try a different title, genre or year.',
                  style: TextStyle(color: _grey, fontSize: 13)),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  _applySearchNow('');
                },
                icon: const Icon(Icons.close_rounded, color: _green, size: 18),
                label: const Text('Clear search',
                    style:
                    TextStyle(color: _green, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: _green),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Text(
              '${results.length} result${results.length == 1 ? '' : 's'} for "$_searchQuery"',
              style: const TextStyle(
                  color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
                  (context, index) => _searchTile(results[index]),
              childCount: results.length,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 14,
              childAspectRatio: 0.48,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }

  Widget _searchTile(Hitv item) {
    final meta = <String>[
      if (item.year != null) '${item.year}',
      if (item.type != null && '${item.type}'.isNotEmpty) '${item.type}',
    ].join(' • ');

    return GestureDetector(
      onTap: () => _openPlayScreen(item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _NetImage(url: item.posterUrl),
                  if (item.rating != null)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: _ratingBadge(item.rating!),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.title ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.2),
          ),
          const SizedBox(height: 2),
          Text(meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _grey, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _ratingBadge(double rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xAA000000),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFFFC107), size: 12),
          const SizedBox(width: 2),
          Text(rating.toStringAsFixed(1),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LOADING / ERROR
  // ---------------------------------------------------------------------------
  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: _green, strokeWidth: 2.5),
          SizedBox(height: 16),
          Text('Loading movies...',
              style: TextStyle(
                  color: _grey, fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildErrorState(HitvProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _card,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: const Icon(Icons.wifi_off_rounded,
                  color: Color(0xFFE50914), size: 32),
            ),
            const SizedBox(height: 16),
            const Text('Something went wrong',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(provider.errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _grey, fontSize: 13)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => provider.fetchHitv(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded, color: Colors.black),
              label: const Text('Retry',
                  style: TextStyle(
                      color: Colors.black, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                padding:
                const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SUCCESS CONTENT — hero PageView, categories, continue watching, sections
  // ---------------------------------------------------------------------------
  Widget _buildSuccessContent(HitvProvider provider) {
    final tabName = SampleData.topTabs[_selectedTopTabIndex];
    final isTrending = tabName.toLowerCase() == 'trending';

    final allItems = HitvFilter.byGenre(
      HitvFilter.byTab(provider.hitvList, tabName),
      _selectedGenre,
    );

    final featured = allItems.take(_heroMax).toList();
    _heroCount = featured.length;

    // Continue watching (resolved from the full provider list)
    final continueWatching = <Hitv>[];
    for (final key in _watched) {
      for (final h in provider.hitvList) {
        if ((h.title ?? '') == key) {
          continueWatching.add(h);
          break;
        }
      }
    }

    // Group by type / genre / section
    final Map<String, List<Hitv>> byType = {};
    final Map<String, List<Hitv>> byGenre = {};
    final Map<String, List<Hitv>> bySection = {};
    for (final item in allItems) {
      byType.putIfAbsent((item.type ?? 'Other').trim(), () => []).add(item);
      for (final g in item.genres) {
        byGenre.putIfAbsent(g.trim(), () => []).add(item);
      }
      for (final s in item.sections) {
        bySection.putIfAbsent(s.trim(), () => []).add(item);
      }
    }

    const priorityGenres = [
      'Action', 'Thriller', 'Drama', 'Romance', 'Comedy', 'Horror',
      'Sci-Fi', 'Fantasy', 'Adventure', 'Crime', 'Animation',
    ];
    final sortedGenres = [
      ...priorityGenres.where((g) => byGenre.containsKey(g)),
      ...byGenre.keys.where((g) => !priorityGenres.contains(g)).toList()
        ..sort(),
    ];

    final children = <Widget>[
      if (featured.isNotEmpty) _buildHeroSlider(featured),
      CategoriesSection(
        categories: SampleData.categories,
        selectedTitle: _selectedGenre,
        onCategoryTap: (cat) {
          if (cat.title != _selectedGenre) InterstitialAdWidget.onTabChanged();
          setState(() {
            _selectedGenre = cat.title;
            _heroIndex = 0;
          });
        },
      ),
      const SizedBox(height: 10),
    ];

    if (allItems.isEmpty) {
      children.add(_buildEmptyFilter(tabName));
    } else {
      // 1) Build every section first ...
      final sections = <Widget>[];

      if (continueWatching.isNotEmpty) {
        sections.add(_buildSection(
          title: 'Continue Watching',
          emoji: '🍿',
          items: continueWatching,
          onSeeAll: _seeAll('Continue Watching', continueWatching),
        ));
      }

      if (isTrending) {
        sections.add(_buildTopCharts(allItems));
      } else {
        for (final e in bySection.entries.where((e) => e.value.isNotEmpty)) {
          sections.add(_buildSection(
            title: e.key,
            emoji: _emojiForSection(e.key),
            items: e.value,
            onSeeAll: _seeAll(e.key, e.value),
          ));
        }
      }

      if (byType.length > 1) {
        for (final e in byType.entries) {
          sections.add(_buildSection(
            title: '${e.key}s',
            emoji: _emojiForType(e.key),
            items: e.value,
            onSeeAll: _seeAll('${e.key}s', e.value),
          ));
        }
      }

      for (final genre in sortedGenres) {
        final list = byGenre[genre]!;
        if (list.isEmpty) continue;
        sections.add(_buildSection(
          title: genre,
          emoji: _emojiForGenre(genre),
          items: list,
          onSeeAll: _seeAll(genre, list),
        ));
      }

      sections.add(_buildSection(
        title: 'All Titles',
        emoji: '🎬',
        items: allItems,
        onSeeAll: _seeAll('All Titles', allItems),
      ));

      // 2) ... then put a native ad first and again after every
      // [_adEverySections] sections. Each ad has its own cacheKey, so
      // when one scrolls up and out of view, the next one is a NEW ad that
      // loads as it comes up from the bottom.
      children.add(_feedAd(0));
      var adIndex = 1;
      for (var i = 0; i < sections.length; i++) {
        children.add(sections[i]);
        final isLast = i == sections.length - 1;
        if ((i + 1) % _adEverySections == 0 && !isLast) {
          children.add(_feedAd(adIndex++));
        }
      }
    }

    children.add(const SizedBox(height: 40));

    return RefreshIndicator(
      color: _green,
      backgroundColor: _card,
      onRefresh: () => provider.fetchHitv(forceRefresh: true),
      child: CustomScrollView(
        key: ValueKey('$_selectedTopTabIndex-$_selectedGenre'),
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // Lazy list: sections and native ads build only near the viewport
          SliverList(delegate: SliverChildListDelegate(children)),
        ],
      ),
    );
  }

  /// Feed native ad #[index]. Own cacheKey per slot (tab/genre included) so
  /// every position is a separate, fresh ad.
  Widget _feedAd(int index) {
    return NativeAdWidget(
      key: ValueKey('home_feed_ad_${_selectedTopTabIndex}_${_selectedGenre}_$index'),
      cacheKey: 'home_feed_ad_$index',
      forceDark: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    );
  }

  // ---------------------------------------------------------------------------
  // HERO SLIDER (PageView.builder)
  // ---------------------------------------------------------------------------
  Widget _buildHeroSlider(List<Hitv> featured) {
    final dotCount = featured.length > 7 ? 7 : featured.length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      height: 470,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          Positioned.fill(
            child: PageView.builder(
              controller: _heroController,
              itemCount: featured.length,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (i) {
                if (!mounted) return;
                setState(() => _heroIndex = i);
              },
              itemBuilder: (_, i) => _buildHero(featured[i]),
            ),
          ),
          if (dotCount > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: IgnorePointer(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(dotCount, (i) {
                    final active = (_heroIndex % dotCount) == i;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 20 : 6,
                      height: 5,
                      decoration: BoxDecoration(
                        color: active ? _green : Colors.white38,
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

  Widget _buildHero(Hitv item) {
    final meta = <String>[
      if (item.year != null) '${item.year}',
      if (item.country != null && item.country!.isNotEmpty) item.country!,
      if (item.rating != null) '⭐ ${item.rating!.toStringAsFixed(1)}',
      if (item.genres.isNotEmpty) item.genres.take(2).join(' • '),
    ].join('  •  ');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openPlayScreen(item),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: Colors.black,
            alignment: Alignment.center,
            child: _NetImage(url: item.posterUrl, fit: BoxFit.contain),
          ),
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
          Positioned(
            left: 18,
            right: 18,
            bottom: 28,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.type != null && item.type!.trim().isNotEmpty)
                  Text(item.type!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _green,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1)),
                const SizedBox(height: 4),
                Text(item.title ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        height: 1.05)),
                const SizedBox(height: 7),
                Text(meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
                if (item.description != null &&
                    item.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(item.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 11, height: 1.3)),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: 150,
                  height: 42,
                  child: ElevatedButton(
                    // Interstitial is shown on the PlayScreen's own Watch Now.
                    onPressed: () => _openPlayScreen(item),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_arrow_rounded, size: 22),
                        SizedBox(width: 5),
                        Text('Watch Now',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ],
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

  // ---------------------------------------------------------------------------
  // HORIZONTAL SECTION
  // ---------------------------------------------------------------------------
  Widget _buildSection({
    required String title,
    required String emoji,
    required List<Hitv> items,
    double posterWidth = 130,
    VoidCallback? onSeeAll,
  }) {
    final preview = _preview(items);

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text('$emoji $title',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                ),
                if (onSeeAll != null)
                  GestureDetector(
                    onTap: onSeeAll,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.arrow_forward_ios_rounded,
                          color: Colors.white70, size: 18),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: posterWidth * 1.40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: preview.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => _posterCard(preview[i], posterWidth),
            ),
          ),
        ],
      ),
    );
  }

  Widget _posterCard(Hitv item, double width) {
    return GestureDetector(
      onTap: () => _openPlayScreen(item),
      child: SizedBox(
        width: width,
        height: width * 1.40,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _NetImage(url: item.posterUrl, width: width, height: width * 1.4),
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
                        Colors.black.withOpacity(0.9)
                      ],
                    ),
                  ),
                ),
              ),
              if (item.rating != null)
                Positioned(right: 6, bottom: 6, child: _ratingBadge(item.rating!)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TOP CHARTS (Trending tab) — ranked horizontal row
  // ---------------------------------------------------------------------------
  Widget _buildTopCharts(List<Hitv> items) {
    final top = items.take(10).toList();

    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.only(top: 20, bottom: 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1A14), Color(0xFF123524), Color(0xFF0A1410)],
        ),
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(55),
          bottomLeft: Radius.circular(55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Text('🔥 Top ${top.length} Trending',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 15),
          SizedBox(
            height: 300,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: top.length,
              itemBuilder: (_, i) => SizedBox(
                width: 200,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 40,
                      top: 0,
                      bottom: 0,
                      right: 0,
                      child: _posterCard(top[i], 160),
                    ),
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 125,
                            fontWeight: FontWeight.w900,
                            height: 0.82,
                            foreground: Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 2.5
                              ..color = _green,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // EMPTY FILTER
  // ---------------------------------------------------------------------------
  Widget _buildEmptyFilter(String tabName) {
    final hasGenre = _selectedGenre != 'All';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off_rounded, color: _grey, size: 56),
          const SizedBox(height: 14),
          Text(
            hasGenre ? 'No $_selectedGenre found' : 'No $tabName found',
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            hasGenre
                ? 'Nothing available in $tabName for "$_selectedGenre".'
                : 'Nothing available in $tabName right now.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _grey, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // EMOJI HELPERS
  // ---------------------------------------------------------------------------
  String _emojiForType(String type) {
    switch (type.toLowerCase()) {
      case 'movie':
        return '🎬';
      case 'series':
        return '📺';
      case 'show':
        return '🎭';
      case 'anime':
        return '🌸';
      case 'documentary':
        return '🎥';
      default:
        return '▶️';
    }
  }

  String _emojiForGenre(String genre) {
    switch (genre.toLowerCase()) {
      case 'action':
        return '💥';
      case 'thriller':
        return '😱';
      case 'drama':
        return '🎭';
      case 'romance':
        return '💖';
      case 'comedy':
        return '😂';
      case 'horror':
        return '👻';
      case 'sci-fi':
        return '🚀';
      case 'fantasy':
        return '🧙';
      case 'adventure':
        return '🗺️';
      case 'crime':
        return '🔍';
      case 'animation':
        return '🎨';
      case 'biography':
        return '📖';
      case 'history':
        return '🏛️';
      case 'music':
        return '🎵';
      case 'sport':
      case 'sports':
        return '⚽';
      default:
        return '🎞️';
    }
  }

  String _emojiForSection(String section) {
    switch (section.toLowerCase()) {
      case 'trending':
        return '🔥';
      case 'new release':
      case 'new releases':
        return '✨';
      case 'top rated':
        return '⭐';
      case 'bollywood':
        return '🪷';
      case 'hollywood':
        return '🌟';
      case 'south indian':
        return '🌴';
      case 'anime':
        return '🌸';
      default:
        return '📽️';
    }
  }
}

// =============================================================================
// NETWORK IMAGE (placeholder / error / loading, decoded near display size)
// =============================================================================
class _NetImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;

  const _NetImage({
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  Widget _box(Widget child) => Container(
    width: width,
    height: height,
    color: const Color(0xFF1E2028),
    alignment: Alignment.center,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u == null || u.isEmpty) {
      return _box(const Icon(Icons.movie, color: Color(0xFF8E8E93)));
    }
    final dpr = MediaQuery.of(context).devicePixelRatio;

    return Image.network(
      u,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: width == null ? null : (width! * dpr).round(),
      cacheHeight: height == null ? null : (height! * dpr).round(),
      errorBuilder: (_, __, ___) =>
          _box(const Icon(Icons.broken_image_outlined, color: Colors.white38)),
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : _box(const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: Colors.white54))),
    );
  }
}

// =============================================================================
// SEE ALL — grid / list toggle, native ads between rows, banner at bottom
// (Hitv version of StudioSeeAllScreen)
// =============================================================================
class _HitvSeeAllScreen extends StatefulWidget {
  final String title;
  final List<Hitv> items;
  final void Function(Hitv item) onTap;

  const _HitvSeeAllScreen({
    required this.title,
    required this.items,
    required this.onTap,
  });

  @override
  State<_HitvSeeAllScreen> createState() => _HitvSeeAllScreenState();
}

class _HitvSeeAllScreenState extends State<_HitvSeeAllScreen> {
  static const Color bg = Color(0xFF111216);

  static const int _postersPerRow = 3;
  static const int _nativeAdEveryRows = 2;
  static const int _nativeAdEveryItems = 6;

  bool _isGrid = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(widget.title,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: _isGrid ? 'Switch to list view' : 'Switch to grid view',
            icon: Icon(
              _isGrid ? Icons.view_list_rounded : Icons.grid_view_rounded,
              color: Colors.white,
            ),
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: widget.items.isEmpty
                ? const Center(
                child: Text('Nothing here yet',
                    style: TextStyle(color: Colors.white70)))
                : (_isGrid ? _buildGrid() : _buildList()),
          ),
          const BannerAdWidget(),
        ],
      ),
    );
  }

  // ── GRID: rows of 3 with a native ad row every couple of rows ─────────────
  Widget _buildGrid() {
    final rowCount = (widget.items.length / _postersPerRow).ceil();
    final List<int?> slots = [];
    for (int row = 0; row < rowCount; row++) {
      slots.add(row);
      if ((row + 1) % _nativeAdEveryRows == 0 && row != rowCount - 1) {
        slots.add(null);
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: slots.length,
      itemBuilder: (_, index) {
        final rowIndex = slots[index];
        if (rowIndex == null) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: NativeAdWidget(forceDark: true),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: _gridRow(rowIndex),
        );
      },
    );
  }

  Widget _gridRow(int rowIndex) {
    final start = rowIndex * _postersPerRow;
    final end = (start + _postersPerRow < widget.items.length)
        ? start + _postersPerRow
        : widget.items.length;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = start; i < end; i++) ...[
          if (i != start) const SizedBox(width: 12),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1 / 1.75,
              child: _gridCard(widget.items[i]),
            ),
          ),
        ],
        for (int i = end; i < start + _postersPerRow; i++) ...[
          const SizedBox(width: 12),
          const Expanded(child: SizedBox.shrink()),
        ],
      ],
    );
  }

  Widget _gridCard(Hitv item) {
    return GestureDetector(
      onTap: () => widget.onTap(item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _NetImage(url: item.posterUrl),
            ),
          ),
          const SizedBox(height: 6),
          Text(item.title ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // ── LIST: row layout with a native ad every few items ─────────────────────
  Widget _buildList() {
    final List<int?> slots = [];
    for (int i = 0; i < widget.items.length; i++) {
      slots.add(i);
      if ((i + 1) % _nativeAdEveryItems == 0 && i != widget.items.length - 1) {
        slots.add(null);
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: slots.length,
      itemBuilder: (_, index) {
        final itemIndex = slots[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: itemIndex == null
              ? const NativeAdWidget(forceDark: true)
              : _listRow(widget.items[itemIndex]),
        );
      },
    );
  }

  Widget _listRow(Hitv item) {
    final meta = <String>[
      if (item.year != null) '${item.year}',
      if (item.type != null && item.type!.isNotEmpty) item.type!,
    ].join(' • ');

    return GestureDetector(
      onTap: () => widget.onTap(item),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 110,
              height: 150,
              child: _NetImage(url: item.posterUrl),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700)),
                if (item.rating != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Color(0xFFFFC107), size: 14),
                      const SizedBox(width: 3),
                      Text(item.rating!.toStringAsFixed(1),
                          style: const TextStyle(
                              color: Color(0xFFFFC107), fontSize: 12)),
                    ],
                  ),
                ],
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(meta,
                      style:
                      const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
                if (item.genres.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(item.genres.take(3).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                      const TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
