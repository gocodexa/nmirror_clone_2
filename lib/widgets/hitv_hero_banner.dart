import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../ads/native_ad_widget.dart';
import '../models/model_movie.dart';

/// Full-width hero banner sourced entirely from real API Hitv data.
class HitvHeroBanner extends StatelessWidget {
  final Hitv hitv;
  final VoidCallback? onPlayTrailer;
  final VoidCallback? onWatchNow;

  const HitvHeroBanner({
    super.key,
    required this.hitv,
    this.onPlayTrailer,
    this.onWatchNow,
  });

  @override
  Widget build(BuildContext context) {
    final title = hitv.title?.toString() ?? '';
    final hasPoster = hitv.posterUrl != null && hitv.posterUrl!.isNotEmpty;
    final hasTrailer = hitv.trailerUrl != null && hitv.trailerUrl!.isNotEmpty;

    return SizedBox(
      height: 280,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Poster Image
          hasPoster
              ? CachedNetworkImage(
                  imageUrl: hitv.posterUrl!,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: const Color(0xFF1A1C24),
                  ),
                  errorWidget: (context, url, error) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1A1C24), Color(0xFF111216)],
                      ),
                    ),
                  ),
                )
              : Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF1A1C24), Color(0xFF111216)],
                    ),
                  ),
                ),

          // Dark gradient overlay
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0x44000000),
                  Color(0xCC000000),
                  Color(0xFF111216),
                ],
                stops: [0.0, 0.35, 0.7, 1.0],
              ),
            ),
          ),

          // Left edge vignette
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0x88000000), Colors.transparent],
                stops: [0.0, 0.4],
              ),
            ),
          ),

          // Content layer
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Genres row
                if (hitv.genres.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: hitv.genres
                        .take(3)
                        .map((g) => _buildGenreChip(g))
                        .toList(),
                  ),
                const SizedBox(height: 8),

                // Title
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    height: 1.15,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        offset: Offset(0, 2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),

                // Meta row: rating • year • country • type
                _buildMetaRow(),
                const SizedBox(height: 10),

                // Description snippet
                if (hitv.description != null && hitv.description!.isNotEmpty)
                  Text(
                    hitv.description!,
                    style: const TextStyle(
                      color: Color(0xFFBDBDBD),
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 12),

                // Action buttons
                Row(
                  children: [
                    // Watch Now
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onWatchNow,
                        icon: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.black,
                          size: 20,
                        ),
                        label: const Text(
                          'Watch Now',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00D26A),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    // Trailer button (only if trailerUrl exists)
                    if (hasTrailer) ...[
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: onWatchNow,
                        icon: const Icon(
                          Icons.movie_filter_outlined,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Trailer',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          side: BorderSide(
                            color: Colors.white.withOpacity(0.35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenreChip(String genre) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 0.6,
        ),
      ),
      child: Text(
        genre,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildMetaRow() {
    final parts = <Widget>[];

    if (hitv.rating != null) {
      parts.add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Colors.amber, size: 13),
          const SizedBox(width: 2),
          Text(
            hitv.rating!.toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.amber,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ));
    }

    if (hitv.year != null) {
      if (parts.isNotEmpty) parts.add(_dot());
      parts.add(Text(
        hitv.year.toString(),
        style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 12),
      ));
    }

    if (hitv.country != null && hitv.country!.isNotEmpty) {
      if (parts.isNotEmpty) parts.add(_dot());
      parts.add(Text(
        hitv.country!,
        style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 12),
      ));
    }

    if (hitv.type != null) {
      if (parts.isNotEmpty) parts.add(_dot());
      parts.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: hitv.type!.toLowerCase() == 'movie'
              ? const Color(0xFFE50914).withOpacity(0.85)
              : const Color(0xFF0078D4).withOpacity(0.85),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          hitv.type!.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ));
    }

    return Row(
      children: parts
          .map((w) => Flexible(child: w))
          .toList(),
    );
  }

  Widget _dot() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 5),
      child: Text(
        '·',
        style: TextStyle(color: Color(0xFF6E6E78), fontSize: 12),
      ),
    );
  }
}

