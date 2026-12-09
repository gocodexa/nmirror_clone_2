import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ads/ad_manager.dart';
import '../ads/native_ad_widget.dart';
import '../ads/rectangle_ad_widget.dart';
import 'studio_model.dart';
import 'studio_screen.dart' show CachedNetworkImageWidget;
import 'studio_see_all_screen.dart';

// =============================================================
// CONTENT DETAIL
// Opens when a poster is tapped. Shows banner, info, synopsis
// and "More Like This". Playback only starts when Play is
// pressed. No ad banners here by design.
// =============================================================

class StudioDetailScreen extends StatefulWidget {
  final StudioContent content;
  final List<StudioContent> allContent;
  final void Function(StudioContent content) onPlay;

  const StudioDetailScreen({
    super.key,
    required this.content,
    required this.allContent,
    required this.onPlay,
  });

  @override
  State<StudioDetailScreen> createState() => _StudioDetailScreenState();
}

class _StudioDetailScreenState extends State<StudioDetailScreen> {
  static const Color bg = Color(0xFF08090D);
  static const Color yellow = Color(0xFFFFE000);

  static const String _favoritesKey = 'studio_favorites';

  bool _liked = false;
  bool _synopsisExpanded = false;

  // Counts taps on this screen (like / share / related items / see all —
  // not Play, which always shows its own interstitial). Shows an
  // interstitial on the 2nd and 3rd tap, then resets.
  int _detailClicks = 0;

  @override
  void initState() {
    super.initState();

    _loadLikedState();
  }

  // =========================================================
  // FAVORITES (PERSISTED)
  // =========================================================

  Future<void> _loadLikedState() async {
    final prefs = await SharedPreferences.getInstance();

    final List<String> ids = prefs.getStringList(_favoritesKey) ?? [];

    if (!mounted) return;

    setState(() {
      _liked = ids.contains(widget.content.id);
    });
  }

  Future<void> _toggleLiked() async {
    final prefs = await SharedPreferences.getInstance();

    final List<String> ids = prefs.getStringList(_favoritesKey) ?? [];

    final String id = widget.content.id;

    final bool nowLiked = !_liked;

    if (nowLiked) {
      if (!ids.contains(id)) {
        ids.add(id);
      }
    } else {
      ids.remove(id);
    }

    await prefs.setStringList(_favoritesKey, ids);

    if (!mounted) return;

    setState(() {
      _liked = nowLiked;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),

        content: Text(
          nowLiked
              ? '${widget.content.title} added to My List'
              : '${widget.content.title} removed from My List',
        ),
      ),
    );
  }

  // =========================================================
  // SHARE
  // =========================================================

  Future<void> _shareContent(StudioContent content) async {
    final List<String> parts = ['Watch "${content.title}" on Zuppe!'];

    if (content.description != null && content.description!.trim().isNotEmpty) {
      parts.add(content.description!.trim());
    }

    if (content.watchUrl != null && content.watchUrl!.trim().isNotEmpty) {
      parts.add(content.watchUrl!.trim());
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: parts.join('\n\n'),
          subject: content.title,

          // Some OEM Android builds (e.g. ColorOS) throw while
          // building the chooser if the title is left null.
          title: 'Share ${content.title}',
        ),
      );
    } catch (e) {
      debugPrint('Share Error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to share ${content.title} right now.')),
      );
    }
  }

  // =========================================================
  // CLICK COUNTER — the 2nd and 3rd tap in a row show an
  // interstitial before the action runs, then the count resets.
  // =========================================================

  void _onDetailClick(VoidCallback action) {
    _detailClicks++;

    if (_detailClicks == 2 || _detailClicks == 3) {
      if (_detailClicks == 3) _detailClicks = 0;

      AdManager.instance.showInterstitial(() {
        if (!mounted) return;
        action();
      });

      return;
    }

    action();
  }

  List<StudioContent> get _relatedItems {
    final StudioContent current = widget.content;

    final List<StudioContent> sameCategory = widget.allContent.where((item) {
      if (item.id == current.id) return false;

      if (current.category != null && current.category!.isNotEmpty) {
        return item.category == current.category;
      }

      return false;
    }).toList();

    if (sameCategory.isNotEmpty) {
      return sameCategory;
    }

    return widget.allContent.where((item) => item.id != current.id).toList();
  }

  @override
  Widget build(BuildContext context) {
    final StudioContent content = widget.content;
    final List<StudioContent> related = _relatedItems;

    return Scaffold(
      backgroundColor: bg,

      body: SafeArea(
        top: false,
        bottom: false,

        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              _buildBanner(content),

              const SizedBox(height: 18),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),

                child: Text(
                  content.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),

                child: _ratingRow(content),
              ),

              const SizedBox(height: 18),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),

                child: _actionRow(content),
              ),

              const SizedBox(height: 22),

              if (content.description != null &&
                  content.description!.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),

                  child: _synopsis(content),
                ),

              const SizedBox(height: 18),

              // NATIVE AD (below Synopsis / See More)
              const NativeAdWidget(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 0),
                // This screen is always dark themed.
                forceDark: true,
              ),

              const SizedBox(height: 26),

              if (related.isNotEmpty) _moreLikeThis(related),

              const SizedBox(height: 26),

              // RECTANGLE AD (bottom of the page)
              const RectangleAdWidget(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 0),
                // This screen is always dark themed.
                forceDark: true,
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // BANNER
  // =========================================================

  Widget _buildBanner(StudioContent content) {
    final String bannerUrl =
        (content.banner != null && content.banner!.trim().isNotEmpty)
        ? content.banner!
        : content.poster;

    final List<String> meta = [];

    if (content.year != null) {
      meta.add(content.year.toString());
    }

    if (content.genres.isNotEmpty) {
      meta.add(content.genres.join(', '));
    } else if (content.genre != null && content.genre!.trim().isNotEmpty) {
      meta.add(content.genre!);
    }

    return SizedBox(
      height: 430,

      child: Stack(
        fit: StackFit.expand,

        children: [
          CachedNetworkImageWidget(imageUrl: bannerUrl, fit: BoxFit.cover),

          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.55),
                      Colors.transparent,
                      Colors.transparent,
                      bg,
                    ],
                    stops: const [0.0, 0.22, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            top: 6,
            left: 2,

            child: SafeArea(
              bottom: false,

              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),

                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),

          Positioned(
            left: 18,
            right: 18,
            bottom: 18,

            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,

              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),

                  child: SizedBox(
                    width: 72,
                    height: 100,

                    child: CachedNetworkImageWidget(
                      imageUrl: content.poster,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      if (content.type != null &&
                          content.type!.trim().isNotEmpty)
                        Text(
                          content.type!.toUpperCase(),
                          style: const TextStyle(
                            color: yellow,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),

                      const SizedBox(height: 3),

                      Text(
                        content.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 3),

                        Text(
                          meta.join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // RATING
  // =========================================================

  Widget _ratingRow(StudioContent content) {
    final double rating = content.rating ?? 0;

    final double starsOutOfFive = (rating / 2).clamp(0, 5);

    final List<Widget> stars = [];

    for (int i = 1; i <= 5; i++) {
      IconData icon;

      if (starsOutOfFive >= i) {
        icon = Icons.star_rounded;
      } else if (starsOutOfFive >= i - 0.5) {
        icon = Icons.star_half_rounded;
      } else {
        icon = Icons.star_border_rounded;
      }

      stars.add(Icon(icon, color: yellow, size: 19));
    }

    return Row(
      children: [
        ...stars,

        const SizedBox(width: 8),

        Text(
          rating > 0 ? '${rating.toStringAsFixed(1)}/10' : 'Not rated',

          style: const TextStyle(
            color: Colors.white70,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // ACTIONS
  // =========================================================

  Widget _actionRow(StudioContent content) {
    return Row(
      children: [
        _circleButton(
          icon: _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,

          color: _liked ? yellow : Colors.white,

          onTap: () => _onDetailClick(_toggleLiked),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: SizedBox(
            height: 48,

            child: ElevatedButton(
              onPressed: () {
                // Play always shows an interstitial first, then plays.
                AdManager.instance.showInterstitial(() {
                  if (!mounted) return;
                  widget.onPlay(content);
                });
              },

              style: ElevatedButton.styleFrom(
                backgroundColor: yellow,
                foregroundColor: Colors.black,
                elevation: 0,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),

              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  Icon(Icons.play_arrow_rounded),

                  SizedBox(width: 6),

                  Text(
                    'Play',

                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(width: 14),

        _circleButton(
          icon: Icons.share_rounded,
          color: Colors.white,

          onTap: () => _onDetailClick(() => _shareContent(content)),
        ),
      ],
    );
  }

  Widget _circleButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        width: 48,
        height: 48,

        decoration: BoxDecoration(
          shape: BoxShape.circle,

          border: Border.all(color: Colors.white24),
        ),

        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  // =========================================================
  // SYNOPSIS
  // =========================================================

  Widget _synopsis(StudioContent content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'Synopsis',

          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          content.description!,

          maxLines: _synopsisExpanded ? null : 3,
          overflow: _synopsisExpanded
              ? TextOverflow.visible
              : TextOverflow.ellipsis,

          style: const TextStyle(
            color: Colors.white70,
            fontSize: 13,
            height: 1.4,
          ),
        ),

        const SizedBox(height: 4),

        GestureDetector(
          onTap: () {
            setState(() {
              _synopsisExpanded = !_synopsisExpanded;
            });
          },

          child: Text(
            _synopsisExpanded ? 'See Less' : 'See More',

            style: const TextStyle(
              color: yellow,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // MORE LIKE THIS
  // =========================================================

  Widget _moreLikeThis(List<StudioContent> related) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),

          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              const Text(
                'More Like This',

                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),

              // Same "see all" arrow used on the Studio home screen's
              // section headers (e.g. "Movies").
              GestureDetector(
                onTap: () => _onDetailClick(() => _openSeeAllRelated(related)),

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
          height: 210,

          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 18),

            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),

            itemCount: related.length,

            separatorBuilder: (_, __) => const SizedBox(width: 12),

            itemBuilder: (context, index) {
              return _relatedCard(related[index]);
            },
          ),
        ),
      ],
    );
  }

  void _openSeeAllRelated(List<StudioContent> related) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudioSeeAllScreen(
          title: 'More Like This',
          items: related,
          onTap: (content) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => StudioDetailScreen(
                  content: content,
                  allContent: widget.allContent,
                  onPlay: widget.onPlay,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _relatedCard(StudioContent content) {
    return GestureDetector(
      onTap: () {
        _onDetailClick(() {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => StudioDetailScreen(
                content: content,
                allContent: widget.allContent,
                onPlay: widget.onPlay,
              ),
            ),
          );
        });
      },

      child: SizedBox(
        width: 125,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),

                child: CachedNetworkImageWidget(
                  imageUrl: content.poster,
                  fit: BoxFit.cover,
                ),
              ),
            ),

            const SizedBox(height: 6),

            Text(
              content.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,

              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),

            if (content.year != null)
              Text(
                content.year.toString(),

                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }
}
