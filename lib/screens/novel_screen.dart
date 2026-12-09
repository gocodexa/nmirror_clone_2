import 'package:flutter/material.dart';

import '../models/model_movie.dart';
import 'feed_native_Ad.dart';

class NovelHubScreen extends StatelessWidget {
  const NovelHubScreen({
    super.key,
    required this.hitvList,
    required this.onItemTap,
  });

  final List<Hitv> hitvList;

  /// Home passes _openPlayScreen here, which goes through PlayScreen.open
  /// (counts the click: every 3rd video click shows an interstitial).
  final ValueChanged<Hitv> onItemTap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        title: const Text(
          'NovelHub',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: hitvList.isEmpty
          ? const Center(
        child: Text(
          'No Hindi content available',
          style: TextStyle(color: Color(0xFF8E8E93)),
        ),
      )
          : CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Native ad first, then a NEW native ad after every
          // 6 posters (2 rows of 3). Each one has its own cacheKey
          // (novel_hub_native_ad_0, _1, _2 ...), so as an ad scrolls
          // out at the top, a fresh ad comes up from the bottom.
          ...gridSliversWithAds<Hitv>(
            items: hitvList,
            prefix: 'novel_hub_native_ad',
            itemsPerChunk: 12,
            adPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            gridPadding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 14,
              childAspectRatio: 0.48,
            ),
            itemBuilder: (context, item) => _tile(item),
          ),

          // Bottom space (same as the old 100px bottom padding)
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _tile(Hitv item) {
    return GestureDetector(
      onTap: () => onItemTap(item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: item.posterUrl != null && item.posterUrl!.isNotEmpty
                  ? Image.network(
                item.posterUrl!,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
                  : _placeholder(),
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
            [
              if (item.year != null) '${item.year}',
              if (item.type?.isNotEmpty == true) item.type!,
            ].join(' • '),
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
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFF1E2028),
      width: double.infinity,
      child: const Center(
        child: Icon(
          Icons.menu_book_rounded,
          color: Color(0xFF8E8E93),
          size: 30,
        ),
      ),
    );
  }
}