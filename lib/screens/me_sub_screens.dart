import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../ads/native_ad_widget.dart';
import '../models/model_movie.dart';
import 'movie_video_play.dart';

// ─────────────────────────────────────────────────────────────────────────────
// 1. OFFLINE DOWNLOADS SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class OfflineDownloadsScreen extends StatelessWidget {
  const OfflineDownloadsScreen({
    super.key,
    required this.items,
    required this.allItems,
  });

  final List<Hitv> items;
  final List<Hitv> allItems;

  void _openPlay(BuildContext context, Hitv hitv) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayScreen(hitv: hitv, allItems: allItems),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const sizeList = ['1.2 GB', '680 MB', '1.5 GB', '450 MB', '820 MB'];
    const qualityList = [
      '1080p Full HD',
      '720p HD',
      '1080p Full HD',
      '720p HD',
      '1080p',
    ];
    const dateList = [
      'Downloaded today',
      'Downloaded yesterday',
      'Downloaded 2 days ago',
      'Downloaded 3 days ago',
      'Downloaded 4 days ago',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Offline Downloads (${items.length})',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFF8E8E93),
            ),
            onPressed: () {},
          ),
        ],
      ),
      body: items.isEmpty
          ? const Center(
        child: Text(
          'No downloaded videos yet',
          style: TextStyle(color: Color(0xFF8E8E93), fontSize: 15),
        ),
      )
          : ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        children: [
          // Storage info banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1C22),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
                width: 0.8,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.sd_storage_rounded,
                          color: Color(0xFF00D26A),
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Device Storage',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D26A)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '3.8 GB Used',
                        style: TextStyle(
                          color: Color(0xFF00D26A),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(
                    value: 0.35,
                    minHeight: 5,
                    backgroundColor: Color(0xFF2C2E37),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFF00D26A),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // CHANGED: dynamic count (was hardcoded "4")
                Text(
                  '45.2 GB available • ${items.length} offline video${items.length == 1 ? '' : 's'} ready to stream without internet',
                  style: const TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          const NativeAdWidget(
            cacheKey: 'downloads_native_ad',
            forceDark: true,
            padding: EdgeInsets.only(bottom: 12),
          ),

          const Text(
            'Downloaded Videos',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),

          // Video cards
          ...List.generate(items.length, (index) {
            final item = items[index];
            final size = sizeList[index % sizeList.length];
            final quality = qualityList[index % qualityList.length];
            final date = dateList[index % dateList.length];

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1B1C22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                  width: 0.8,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openPlay(context, item),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Poster / thumbnail
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(
                          children: [
                            SizedBox(
                              width: 120,
                              height: 74,
                              child: (item.posterUrl != null &&
                                  item.posterUrl!.isNotEmpty)
                                  ? CachedNetworkImage(
                                imageUrl: item.posterUrl!,
                                fit: BoxFit.cover,
                                placeholder: (context, url) =>
                                    Container(
                                      color: const Color(0xFF262730),
                                    ),
                                errorWidget:
                                    (context, url, error) =>
                                    Container(
                                      color: const Color(0xFF262730),
                                      child: const Icon(
                                        Icons.movie_creation_outlined,
                                        color: Colors.white38,
                                      ),
                                    ),
                              )
                                  : Container(
                                color: const Color(0xFF262730),
                                child: const Icon(
                                  Icons.movie_creation_outlined,
                                  color: Colors.white38,
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.2),
                                      Colors.black.withValues(alpha: 0.6),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const Positioned.fill(
                              child: Center(
                                child: Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF00D26A),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  color: Colors.black,
                                  size: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Video info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.title ?? 'Movie'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF00D26A)
                                        .withValues(alpha: 0.15),
                                    borderRadius:
                                    BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    quality,
                                    style: const TextStyle(
                                      color: Color(0xFF00D26A),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  size,
                                  style: const TextStyle(
                                    color: Color(0xFF8E8E93),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              date,
                              style: const TextStyle(
                                color: Color(0xFF6E6E78),
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Padding(
                        padding: EdgeInsets.only(top: 24),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF8E8E93),
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. ME POSTS SCREEN (2-3 videos with author, captions, interactions)
// ─────────────────────────────────────────────────────────────────────────────

class MePostsScreen extends StatefulWidget {
  const MePostsScreen({
    super.key,
    required this.videos,
    required this.allItems,
  });

  final List<Hitv> videos;
  final List<Hitv> allItems;

  @override
  State<MePostsScreen> createState() => _MePostsScreenState();
}

class _MePostsScreenState extends State<MePostsScreen> {
  final Map<int, bool> _likedPosts = {};
  final Map<int, int> _likeCounts = {0: 342, 1: 215, 2: 580};

  void _openPlay(BuildContext context, Hitv hitv) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayScreen(hitv: hitv, allItems: widget.allItems),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final postList = widget.videos.take(3).toList();

    final captions = [
      'Just finished watching this high-octane thriller! The background score and action choreography are unbelievable 🔥 Definitely a 9/10 recommended watch.',
      'Masterclass cinema! One of the best action epics this year. The climax twist had me on the edge of my seat 🎬✨ Stream it in HD!',
      'Can\'t stop listening to the soundtrack! Re-watching this scene for the third time today. What do you think about the ending? 🍿',
    ];

    final times = ['2 hours ago', 'Yesterday', '3 days ago'];

    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'My Posts (${postList.length})',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: postList.isEmpty
          ? const Center(
        child: Text(
          'No posts yet',
          style: TextStyle(color: Color(0xFF8E8E93), fontSize: 15),
        ),
      )
          : ListView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
        itemCount: postList.length,
        itemBuilder: (context, index) {
          final video = postList[index];
          final caption = captions[index % captions.length];
          final time = times[index % times.length];
          final isLiked = _likedPosts[index] ?? false;
          final likeCount =
              (_likeCounts[index] ?? 200) + (isLiked ? 1 : 0);

          final postCard = Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1C22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
                width: 0.8,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Author header
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF00D26A),
                              Color(0xFF007A3D),
                            ],
                          ),
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Text(
                                  'N-mirror Member',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(
                                  Icons.verified_rounded,
                                  color: Color(0xFF00D26A),
                                  size: 14,
                                ),
                              ],
                            ),
                            Text(
                              '@N-mirror_member • $time',
                              style: const TextStyle(
                                color: Color(0xFF8E8E93),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          color: Color(0xFF8E8E93),
                          size: 20,
                        ),
                        onPressed: () {},
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Text(
                    caption,
                    style: const TextStyle(
                      color: Color(0xFFE0E0E0),
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Video card
                  GestureDetector(
                    onTap: () => _openPlay(context, video),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        children: [
                          AspectRatio(
                            aspectRatio: 16 / 9,
                            child: (video.posterUrl != null &&
                                video.posterUrl!.isNotEmpty)
                                ? CachedNetworkImage(
                              imageUrl: video.posterUrl!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  Container(
                                    color: const Color(0xFF262730),
                                  ),
                              errorWidget:
                                  (context, url, error) =>
                                  Container(
                                    color: const Color(0xFF262730),
                                    child: const Icon(
                                      Icons.movie_creation_outlined,
                                      color: Colors.white38,
                                      size: 40,
                                    ),
                                  ),
                            )
                                : Container(
                              color: const Color(0xFF262730),
                              child: const Icon(
                                Icons.movie_creation_outlined,
                                color: Colors.white38,
                                size: 40,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.75),
                                  ],
                                  stops: const [0.4, 1.0],
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: Center(
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF00D26A),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.black,
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 10,
                            left: 12,
                            right: 12,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${video.title ?? 'Movie'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black
                                        .withValues(alpha: 0.7),
                                    borderRadius:
                                    BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'HD • 02:45',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Interaction row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () {
                          setState(() {
                            _likedPosts[index] = !isLiked;
                          });
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isLiked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isLiked
                                    ? const Color(0xFFE50914)
                                    : const Color(0xFF8E8E93),
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$likeCount',
                                style: TextStyle(
                                  color: isLiked
                                      ? const Color(0xFFE50914)
                                      : const Color(0xFF8E8E93),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () {},
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: Color(0xFF8E8E93),
                                size: 17,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Comments',
                                style: TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () {},
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.share_outlined,
                                color: Color(0xFF8E8E93),
                                size: 18,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Share',
                                style: TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );

          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                postCard,
                const NativeAdWidget(
                  cacheKey: 'posts_native_ad',
                  forceDark: true,
                  padding: EdgeInsets.only(bottom: 14),
                ),
              ],
            );
          }

          return postCard;
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. ME VIDEO LIST SCREEN (My List, My Likes, Watch History)
// ─────────────────────────────────────────────────────────────────────────────

class MeVideoListScreen extends StatelessWidget {
  const MeVideoListScreen({
    super.key,
    required this.title,
    required this.items,
    required this.allItems,
    this.badgeText,
  });

  final String title;
  final List<Hitv> items;
  final List<Hitv> allItems;
  final String? badgeText;

  void _openPlay(BuildContext context, Hitv hitv) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayScreen(hitv: hitv, allItems: allItems),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          '$title (${items.length})',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: items.isEmpty
          ? const Center(
              child: Text(
                'No items found',
                style: TextStyle(color: Color(0xFF8E8E93), fontSize: 15),
              ),
            )
          : CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(
                  child: NativeAdWidget(
                    cacheKey: 'video_list_native_ad',
                    forceDark: true,
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.48,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
          final item = items[index];

          // CHANGED: safe string conversion (type can be an int)
          final meta = <String>[
            if (item.year != null) '${item.year}',
            if (item.type != null && '${item.type}'.isNotEmpty)
              '${item.type}',
          ].join(' • ');

          return GestureDetector(
            onTap: () => _openPlay(context, item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        (item.posterUrl != null &&
                            item.posterUrl!.isNotEmpty)
                            ? CachedNetworkImage(
                          imageUrl: item.posterUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              Container(
                                color: const Color(0xFF1E2028),
                              ),
                          errorWidget: (context, url, error) =>
                              Container(
                                color: const Color(0xFF1E2028),
                                child: const Icon(
                                  Icons.movie_creation_outlined,
                                  color: Color(0xFF8E8E93),
                                ),
                              ),
                        )
                            : Container(
                          color: const Color(0xFF1E2028),
                          child: const Icon(
                            Icons.movie_creation_outlined,
                            color: Color(0xFF8E8E93),
                          ),
                        ),
                        // Rating badge
                        if (item.rating != null)
                          Positioned(
                            top: 5,
                            left: 5,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                Colors.black.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    color: Colors.amber,
                                    size: 11,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    item.rating!.toStringAsFixed(1),
                                    style: const TextStyle(
                                      color: Colors.amber,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // Custom badge (Saved / Liked)
                        if (badgeText != null)
                          Positioned(
                            top: 5,
                            right: 5,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00D26A),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                badgeText!,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${item.title ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
                    );
                  },
                  childCount: items.length,
                ),
              ),
            ),
          ],
        ),
      );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. HOT NOVELS SCREEN ("Hot" videos from cached data)
// ─────────────────────────────────────────────────────────────────────────────

class HotNovelsScreen extends StatelessWidget {
  const HotNovelsScreen({
    super.key,
    required this.hotVideos,
    required this.allItems,
  });

  final List<Hitv> hotVideos;
  final List<Hitv> allItems;

  void _openPlay(BuildContext context, Hitv hitv) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayScreen(hitv: hitv, allItems: allItems),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Row(
          children: [
            Text(
              'Hot Novels & Trending',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 6),
            Icon(
              Icons.local_fire_department_rounded,
              color: Color(0xFFFF5722),
              size: 20,
            ),
          ],
        ),
      ),
      body: hotVideos.isEmpty
          ? const Center(
        child: Text(
          'No hot novel content available',
          style: TextStyle(color: Color(0xFF8E8E93)),
        ),
      )
          : CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Header banner
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF880E4F), Color(0xFF311B92)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF5722),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          '🔥 HOT NOVELS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Daily Updated',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Trending Romantic & Action Novels',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Full episodes, free offline downloads, and multi-dub audio streaming.',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),

          // Native Ad
          const SliverToBoxAdapter(
            child: NativeAdWidget(
              cacheKey: 'hot_novels_native_ad',
              forceDark: true,
              padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
            ),
          ),

          // Grid of hot videos
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
            sliver: SliverGrid(
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 14,
                childAspectRatio: 0.48,
              ),
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final item = hotVideos[index];

                  return GestureDetector(
                    onTap: () => _openPlay(context, item),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                (item.posterUrl != null &&
                                    item.posterUrl!.isNotEmpty)
                                    ? CachedNetworkImage(
                                  imageUrl: item.posterUrl!,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) =>
                                      Container(
                                        color:
                                        const Color(0xFF1E2028),
                                      ),
                                  errorWidget:
                                      (context, url, error) =>
                                      Container(
                                        color:
                                        const Color(0xFF1E2028),
                                        child: const Icon(
                                          Icons.menu_book_rounded,
                                          color: Color(0xFF8E8E93),
                                        ),
                                      ),
                                )
                                    : Container(
                                  color: const Color(0xFF1E2028),
                                  child: const Icon(
                                    Icons.menu_book_rounded,
                                    color: Color(0xFF8E8E93),
                                  ),
                                ),
                                // HOT badge
                                Positioned(
                                  top: 5,
                                  left: 5,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF3D00)
                                          .withValues(alpha: 0.9),
                                      borderRadius:
                                      BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'HOT',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                                // HD Dub pill
                                Positioned(
                                  bottom: 5,
                                  right: 5,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black
                                          .withValues(alpha: 0.75),
                                      borderRadius:
                                      BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'HD Dub',
                                      style: TextStyle(
                                        color: Color(0xFF00D26A),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${item.title ?? ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        // CHANGED: safe string conversion (genre can be an int)
                        Text(
                          item.genres.isNotEmpty
                              ? '${item.genres.first}'
                              : 'Novel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF8E8E93),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  );
                },
                childCount: hotVideos.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. COMMUNITY SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const topics = [
      {
        'tag': '#MovieDiscussions',
        'title': 'What movie had the most unexpected plot twist?',
        'posts': '1.4k posts',
      },
      {
        'tag': '#AnimeClub',
        'title': 'Top upcoming action anime series release dates in 2026',
        'posts': '890 posts',
      },
      {
        'tag': '#BollywoodHits',
        'title': 'Box office records: Which blockbuster reigned supreme?',
        'posts': '2.1k posts',
      },
      {
        'tag': '#Soundtracks',
        'title': 'Favorite cinematic theme songs of all time',
        'posts': '640 posts',
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Community Hub',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1B2B33), Color(0xFF1C3A4D)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🌟 Welcome to N-mirror Community',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Join discussions, share your movie reviews, and discover fan recommendations.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const NativeAdWidget(
            cacheKey: 'community_native_ad',
            forceDark: true,
            padding: EdgeInsets.only(bottom: 12),
          ),
          const Text(
            'Trending Discussions',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...topics.map(
                (t) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1B1C22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t['tag']!,
                    style: const TextStyle(
                      color: Color(0xFF00D26A),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t['title']!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t['posts']!,
                    style: const TextStyle(
                      color: Color(0xFF8E8E93),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. MESSAGES SCREEN (Notifications)
// ─────────────────────────────────────────────────────────────────────────────

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const messages = [
      {
        'title': 'New Release Alert!',
        'body':
        'Pushpa 2: The Rule is now streaming in Ultra HD 4K with Hindi dubbing.',
        'time': '10 min ago',
        'icon': Icons.movie_rounded,
        'color': Color(0xFF00D26A),
      },
      {
        'title': 'Download Completed',
        'body':
        'Master [Hindi] (1080p) has finished downloading and is ready offline.',
        'time': '2 hours ago',
        'icon': Icons.download_done_rounded,
        'color': Color(0xFF448AFF),
      },
      {
        'title': 'Reward Coins Claimed',
        'body':
        'You received +50 bonus coins for checking in today! Enjoy watching.',
        'time': 'Yesterday',
        'icon': Icons.stars_rounded,
        'color': Color(0xFFFFD700),
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Notifications (3)',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const NativeAdWidget(
            cacheKey: 'messages_native_ad',
            forceDark: true,
            padding: EdgeInsets.symmetric(vertical: 8),
          ),

          ...messages.map((m) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(

              color: const Color(0xFF1B1C22),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (m['color'] as Color).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    m['icon'] as IconData,
                    color: m['color'] as Color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            m['title'] as String,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            m['time'] as String,
                            style: const TextStyle(
                              color: Color(0xFF8E8E93),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m['body'] as String,
                        style: const TextStyle(
                          color: Color(0xFFBDBDBD),
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )),
          const SizedBox(height: 4),

        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 7. MY COMMENTS SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class MyCommentsScreen extends StatelessWidget {
  const MyCommentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const comments = [
      {
        'movie': 'Master [Hindi]',
        'comment':
        'The soundtrack and background score during the fight scenes were unreal! Loved the performance.',
        'time': 'Yesterday',
        'likes': '14 likes',
      },
      {
        'movie': 'Clayface [Hindi Dubbed]',
        'comment':
        'The psychological elements and mystery kept me hooked from start to finish. Best thriller this month.',
        'time': '3 days ago',
        'likes': '28 likes',
      },
      {
        'movie': 'Pattas [Hindi Dubbed]',
        'comment':
        'Super martial arts choreography and family emotion. Must watch in HD.',
        'time': 'Last week',
        'likes': '9 likes',
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'My Comments (3)',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const NativeAdWidget(
            cacheKey: 'comments_native_ad',
            forceDark: true,
            padding: EdgeInsets.symmetric(vertical: 8),
          ),
          ...comments.map((c) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1C22),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      c['movie']!,
                      style: const TextStyle(
                        color: Color(0xFF00D26A),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      c['time']!,
                      style: const TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  c['comment']!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.thumb_up_alt_outlined,
                      color: Color(0xFF8E8E93),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      c['likes']!,
                      style: const TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )),
          const SizedBox(height: 4),

        ],
      ),
    );
  }
}