import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/model_movie.dart';

/// A poster card built entirely from real API data (poster_url, title, genres, rating, year).
class HitvPosterCard extends StatelessWidget {
  final Hitv hitv;
  final VoidCallback? onTap;
  final double width;
  final double posterHeight;

  const HitvPosterCard({
    super.key,
    required this.hitv,
    this.onTap,
    this.width = 116,
    this.posterHeight = 164,
  });

  @override
  Widget build(BuildContext context) {
    final title = hitv.title?.toString() ?? 'Unknown';
    final hasPoster = hitv.posterUrl != null && hitv.posterUrl!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Poster image
            Container(
              height: posterHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.45),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Poster image from API
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: hasPoster
                        ? CachedNetworkImage(
                            imageUrl: hitv.posterUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => _buildShimmer(),
                            errorWidget: (context, url, error) =>
                                _buildFallbackPoster(title),
                          )
                        : _buildFallbackPoster(title),
                  ),

                  // Bottom gradient overlay for readability
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 64,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(10),
                        bottomRight: Radius.circular(10),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withOpacity(0.88),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Rating badge — top right
                  if (hitv.rating != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _buildRatingBadge(hitv.rating!),
                    ),

                  // Type badge — top left
                  if (hitv.type != null)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: _buildTypeBadge(hitv.type!),
                    ),

                  // Trailer play button indicator if trailerUrl is available
                  if (hitv.trailerUrl != null && hitv.trailerUrl!.isNotEmpty)
                    Positioned(
                      bottom: 28,
                      right: 6,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D26A).withOpacity(0.9),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00D26A).withOpacity(0.4),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.black,
                          size: 18,
                        ),
                      ),
                    ),

                  // Bottom: year + country
                  Positioned(
                    bottom: 6,
                    left: 6,
                    right: 34,
                    child: Text(
                      [
                        if (hitv.year != null) hitv.year.toString(),
                        if (hitv.country != null && hitv.country!.isNotEmpty)
                          hitv.country,
                      ].join(' · '),
                      style: const TextStyle(
                        color: Color(0xFFBDBDBD),
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),

            // Title
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFFE0E0E0),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            // Genres chips row
            if (hitv.genres.isNotEmpty) ...[
              const SizedBox(height: 3),
              _buildGenrePill(hitv.genres.first),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color(0xFF1E2028),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF00D26A),
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackPoster(String title) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E2028), Color(0xFF111216)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.movie_creation_outlined,
              color: Color(0xFF3A3B45),
              size: 36,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF5E5F6A),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingBadge(double rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.75),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: Colors.amber.withOpacity(0.5),
          width: 0.6,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Colors.amber, size: 10),
          const SizedBox(width: 2),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.amber,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeBadge(String type) {
    final isMovie = type.toLowerCase() == 'movie';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: isMovie
            ? const Color(0xFFE50914).withOpacity(0.85)
            : const Color(0xFF0078D4).withOpacity(0.85),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        type.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          height: 1.0,
        ),
      ),
    );
  }

  Widget _buildGenrePill(String genre) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2028),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 0.6,
        ),
      ),
      child: Text(
        genre,
        style: const TextStyle(
          color: Color(0xFF9E9EA8),
          fontSize: 9.5,
          fontWeight: FontWeight.w500,
          height: 1.0,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

