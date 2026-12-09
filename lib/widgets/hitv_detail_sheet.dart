import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/model_movie.dart';

/// Bottom sheet modal that shows full detail of a [Hitv] item from the API.
class HitvDetailSheet extends StatelessWidget {
  final Hitv hitv;
  final VoidCallback? onWatchNow;
  final VoidCallback? onPlayTrailer;

  const HitvDetailSheet({
    super.key,
    required this.hitv,
    this.onWatchNow,
    this.onPlayTrailer,
  });

  @override
  Widget build(BuildContext context) {
    final title = hitv.title?.toString() ?? 'Unknown';
    final hasPoster = hitv.posterUrl != null && hitv.posterUrl!.isNotEmpty;
    final hasTrailer = hitv.trailerUrl != null && hitv.trailerUrl!.isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1A1C24),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 14),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Poster + info row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Poster thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 80,
                    height: 116,
                    child: hasPoster
                        ? CachedNetworkImage(
                            imageUrl: hitv.posterUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                                color: const Color(0xFF262730)),
                            errorWidget: (_, __, ___) => Container(
                              color: const Color(0xFF262730),
                              child: const Icon(
                                Icons.movie_creation_outlined,
                                color: Color(0xFF3A3B45),
                                size: 28,
                              ),
                            ),
                          )
                        : Container(
                            color: const Color(0xFF262730),
                            child: const Icon(
                              Icons.movie_creation_outlined,
                              color: Color(0xFF3A3B45),
                              size: 28,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 14),

                // Info column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),

                      // Year · Country · Type
                      Text(
                        [
                          if (hitv.year != null) hitv.year.toString(),
                          if (hitv.country != null && hitv.country!.isNotEmpty)
                            hitv.country,
                          if (hitv.type != null) hitv.type!.toUpperCase(),
                        ].join(' · '),
                        style: const TextStyle(
                          color: Color(0xFF9E9E9E),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Rating badge
                      if (hitv.rating != null)
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFF00D26A).withOpacity(0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star_rounded,
                                      color: Colors.amber, size: 13),
                                  const SizedBox(width: 3),
                                  Text(
                                    hitv.rating!.toStringAsFixed(1),
                                    style: const TextStyle(
                                      color: Colors.amber,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Trailer URL indicator
                            if (hasTrailer)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFFE50914).withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_circle_outline_rounded,
                                        color: Color(0xFFE50914), size: 12),
                                    SizedBox(width: 3),
                                    Text(
                                      'Trailer',
                                      style: TextStyle(
                                        color: Color(0xFFE50914),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Genres chips
          if (hitv.genres.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: 28,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: hitv.genres.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, i) => _buildGenreChip(hitv.genres[i]),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Sections chips
          if (hitv.sections.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: 26,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: hitv.sections.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, i) =>
                      _buildSectionChip(hitv.sections[i]),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Description
          if (hitv.description != null && hitv.description!.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                hitv.description!,
                style: const TextStyle(
                  color: Color(0xFFBDBDBD),
                  fontSize: 13,
                  height: 1.5,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onWatchNow,
                    icon: const Icon(Icons.play_arrow_rounded,
                        color: Colors.black, size: 20),
                    label: const Text(
                      'Watch Now',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00D26A),
                      minimumSize: const Size(double.infinity, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                if (hasTrailer) ...[
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: onPlayTrailer,
                    icon: const Icon(Icons.smart_display_outlined,
                        size: 18, color: Colors.white),
                    label: const Text(
                      'Trailer',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      side: BorderSide(color: Colors.white.withOpacity(0.25)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenreChip(String genre) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF262730),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF00D26A).withOpacity(0.3),
          width: 0.7,
        ),
      ),
      child: Text(
        genre,
        style: const TextStyle(
          color: Color(0xFF00D26A),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildSectionChip(String section) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2028),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.12),
          width: 0.6,
        ),
      ),
      child: Text(
        section,
        style: const TextStyle(
          color: Color(0xFF9E9E9E),
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

