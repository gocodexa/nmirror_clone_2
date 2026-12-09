import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ads/native_ad_widget.dart';
import '../models/model_movie.dart';
import '../repository/data_provider.dart';
import '../widgets/me_widgets.dart';
import 'me_sub_screens.dart'; // <- use the real name of the file that holds
//    OfflineDownloadsScreen, MePostsScreen, etc.
import 'movie_video_play.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  static final List<Hitv> _fallbackStaticVideos = [
    Hitv(
      title: 'Pattas [Hindi Dubbed]',
      description:
      'A martial arts practitioner and his son fight to preserve an ancient Tamil martial arts form.',
      type: 'Movie',
      genres: ['Action', 'Drama'],
      rating: 8.2,
      sections: ['Trending'],
      posterUrl:
      'https://images.unsplash.com/photo-1536440136628-849c177e76a1?w=500',
      trailerUrl:
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      year: 2024,
      country: 'India',
    ),
    Hitv(
      title: 'Master [Hindi]',
      description:
      'An alcoholic professor is sent to a juvenile school, where he clashes with a ruthless gangster.',
      type: 'Movie',
      genres: ['Action', 'Thriller'],
      rating: 8.8,
      sections: ['Trending'],
      posterUrl:
      'https://images.unsplash.com/photo-1574375927938-d5a98e8ffe85?w=500',
      trailerUrl:
      'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
      year: 2024,
      country: 'India',
    ),
    Hitv(
      title: 'Mandaadi [Hindi]',
      description:
      'An intense action drama set against the backdrop of coastal communities and fierce rivalries.',
      type: 'Movie',
      genres: ['Action', 'Crime'],
      rating: 7.9,
      sections: ['Top Rated'],
      posterUrl:
      'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?w=500',
      trailerUrl:
      'https://raw.githubusercontent.com/cvg/megaflow/main/assets/apple.mp4',
      year: 2025,
      country: 'India',
    ),
    Hitv(
      title: 'Pushpa 2: The Rule',
      description:
      'Pushpa Raj continues to reign over the red sandalwood smuggling syndicate.',
      type: 'Movie',
      genres: ['Action', 'Thriller'],
      rating: 9.1,
      sections: ['Trending'],
      posterUrl:
      'https://images.unsplash.com/photo-1518791841217-8f162f1e1131?w=500',
      trailerUrl:
      'https://raw.githubusercontent.com/cvg/megaflow/main/assets/chamaleon.mp4',
      year: 2024,
      country: 'India',
    ),
    Hitv(
      title: 'Clayface [Hindi Dubbed]',
      description:
      'A dark psychological thriller following a vigilante in the shadows.',
      type: 'Movie',
      genres: ['Thriller', 'Action'],
      rating: 8.5,
      sections: ['Trending'],
      posterUrl:
      'https://images.unsplash.com/photo-1478760329108-5c3ed9d495a0?w=500',
      trailerUrl:
      'https://raw.githubusercontent.com/cvg/megaflow/main/assets/longboard.mp4',
      year: 2026,
      country: 'Hollywood',
    ),
    Hitv(
      title: 'Street Fighter [Hindi]',
      description:
      'World warriors clash in the ultimate tournament for honor and glory.',
      type: 'Movie',
      genres: ['Action', 'Martial Arts'],
      rating: 8.4,
      sections: ['Trending'],
      posterUrl:
      'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?w=500',
      trailerUrl:
      'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
      year: 2026,
      country: 'Hollywood',
    ),
  ];

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------
  void _openPlayScreen(BuildContext context, Hitv hitv, List<Hitv> allItems) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayScreen(hitv: hitv, allItems: allItems),
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  /// Takes [count] items starting at [start]; wraps around if the list is
  /// short, so every page always has something to show.
  List<Hitv> _slice(List<Hitv> all, int start, int count) {
    if (all.isEmpty) return [];
    final n = count < all.length ? count : all.length;
    return List.generate(n, (i) => all[(start + i) % all.length]);
  }

  /// "Hot" videos = type / section / genre contains the word "hot".
  /// Change the word here if your API uses something else (e.g. "novel").
  bool _isHot(Hitv h) {
    bool hot(Object? v) => '$v'.trim().toLowerCase().contains('hot');
    return hot(h.type) || h.sections.any(hot) || h.genres.any(hot);
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final hitvProvider = context.watch<HitvProvider>();
    final cachedList = hitvProvider.hitvList;

    // Use cached data if available; otherwise use static fallback videos
    final List<Hitv> allVideos =
    cachedList.isNotEmpty ? cachedList : _fallbackStaticVideos;

    final List<Hitv> historyVideos = allVideos.take(5).toList();

    final List<Hitv> downloadedVideos = allVideos.length > 5
        ? allVideos.skip(2).take(4).toList()
        : allVideos.take(3).toList();

    final List<Hitv> postVideos = _slice(allVideos, 0, 3); // 2-3 videos
    final List<Hitv> myListVideos = _slice(allVideos, 1, 8);
    final List<Hitv> myLikesVideos = _slice(allVideos, 3, 12);
    final List<Hitv> hotVideos = allVideos.where(_isHot).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Profile header
          const ProfileHeader(
            userId: '1045428178',
            userName: 'N-mirror Member',
          ),

          const SizedBox(height: 12),
          const NativeAdWidget(
            cacheKey: 'me_screen_native_ad',
            forceDark: true,
            padding: EdgeInsets.symmetric(horizontal: 14),
          ),
          // 2. Hot Novels card



          const SizedBox(height: 12),

          // 3. Menu group 1
          _buildMenuGroup([
            ProfileMenuItem(
              icon: Icons.history_rounded,
              title: 'Watch History',
              count: '${historyVideos.length}',
              onTap: () => _push(
                context,
                MeVideoListScreen(
                  title: 'Watch History',
                  items: historyVideos,
                  allItems: allVideos,
                ),
              ),
              bottomContent:
              _buildWatchHistoryRow(context, historyVideos, allVideos),
            ),
            _buildDivider(),
            ProfileMenuItem(
              icon: Icons.download_done_rounded,
              title: 'Offline Downloads',
              count: '${downloadedVideos.length}',
              onTap: () => _push(
                context,
                OfflineDownloadsScreen(
                  items: downloadedVideos,
                  allItems: allVideos,
                ),
              ),
              bottomContent:
              _buildDownloadsRow(context, downloadedVideos, allVideos),
            ),
            _buildDivider(),
            ProfileMenuItem(
              icon: Icons.bookmark_border_rounded,
              title: 'My List',
              count: '${myListVideos.length}',
              onTap: () => _push(
                context,
                MeVideoListScreen(
                  title: 'My List',
                  items: myListVideos,
                  allItems: allVideos,
                  badgeText: 'SAVED',
                ),
              ),
            ),
            _buildDivider(),
            ProfileMenuItem(
              icon: Icons.thumb_up_alt_outlined,
              title: 'My Likes',
              count: '${myLikesVideos.length}',
              onTap: () => _push(
                context,
                MeVideoListScreen(
                  title: 'My Likes',
                  items: myLikesVideos,
                  allItems: allVideos,
                  badgeText: 'LIKED',
                ),
              ),
            ),
            _buildDivider(),
            ProfileMenuItem(
              icon: Icons.notifications_none_rounded,
              title: 'Messages',
              badgeCount: 3,
              onTap: () => _push(context, const MessagesScreen()),
            ),
          ]),

          const SizedBox(height: 12),

          // 4. Menu group 2
          _buildMenuGroup([
            ProfileMenuItem(
              icon: Icons.adjust_rounded,
              title: 'Community',
              count: '1.2k',
              onTap: () => _push(context, const CommunityScreen()),
            ),
            _buildDivider(),
            ProfileMenuItem(
              icon: Icons.add_circle_outline_rounded,
              title: 'Posts',
              count: '${postVideos.length}',
              onTap: () => _push(
                context,
                MePostsScreen(videos: postVideos, allItems: allVideos),
              ),
            ),
            _buildDivider(),
            ProfileMenuItem(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'My Comments',
              count: '3',
              onTap: () => _push(context, const MyCommentsScreen()),
            ),
          ]),

          const SizedBox(height: 14),

          // 5. Native Ad


          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildMenuGroup(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1C22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.8,
        ),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 0.8,
      color: Colors.white.withValues(alpha: 0.05),
      indent: 48,
    );
  }

  Widget _buildWatchHistoryRow(
      BuildContext context,
      List<Hitv> historyVideos,
      List<Hitv> allVideos,
      ) {
    const progressList = [0.75, 0.40, 0.90, 0.60, 0.85];
    const timeInfoList = [
      '45m left',
      '1h 10m left',
      '15m left',
      '55m left',
      '30m left',
    ];
    const gradientList = [
      [Color(0xFF8D6E63), Color(0xFF3E2723)],
      [Color(0xFF37474F), Color(0xFF102027)],
      [Color(0xFF4A148C), Color(0xFF1A0033)],
      [Color(0xFF1B2B33), Color(0xFF1C3A2F)],
      [Color(0xFF5A1A24), Color(0xFF22050A)],
    ];

    return SizedBox(
      height: 116,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: historyVideos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = historyVideos[index];
          final progress = progressList[index % progressList.length];
          final timeInfo = timeInfoList[index % timeInfoList.length];
          final gradients = gradientList[index % gradientList.length];

          return WatchHistoryCard(
            title: '${item.title ?? 'Movie'}',
            progress: progress,
            posterUrl: item.posterUrl,
            timeInfo: timeInfo,
            gradientColors: gradients,
            onTap: () => _openPlayScreen(context, item, allVideos),
          );
        },
      ),
    );
  }

  Widget _buildDownloadsRow(
      BuildContext context,
      List<Hitv> downloadedVideos,
      List<Hitv> allVideos,
      ) {
    const sizeInfoList = [
      '1080p • 1.2 GB',
      '720p • 680 MB',
      '1080p • 1.5 GB',
      '720p • 450 MB',
    ];
    const qualityList = ['Full HD', 'HD', 'Full HD', 'HD'];
    const gradientList = [
      [Color(0xFF1B2B33), Color(0xFF1C3A2F)],
      [Color(0xFF3E2723), Color(0xFF1A000C)],
      [Color(0xFF1A237E), Color(0xFF070B24)],
      [Color(0xFF37474F), Color(0xFF102027)],
    ];

    return SizedBox(
      height: 116,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: downloadedVideos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = downloadedVideos[index];
          final sizeInfo = sizeInfoList[index % sizeInfoList.length];
          final quality = qualityList[index % qualityList.length];
          final gradients = gradientList[index % gradientList.length];

          return OfflineDownloadCard(
            title: '${item.title ?? 'Movie'}',
            posterUrl: item.posterUrl,
            sizeInfo: sizeInfo,
            quality: quality,
            gradientColors: gradients,
            onTap: () => _openPlayScreen(context, item, allVideos),
          );
        },
      ),
    );
  }
}