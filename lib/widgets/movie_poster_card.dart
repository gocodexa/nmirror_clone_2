import 'package:flutter/material.dart';
import '../models/movie_data.dart';
import 'custom_poster_art.dart';

class MoviePosterCard extends StatelessWidget {
  final MovieItem movie;
  final VoidCallback? onTap;
  final double width;
  final double posterHeight;

  const MoviePosterCard({
    super.key,
    required this.movie,
    this.onTap,
    this.width = 112,
    this.posterHeight = 158,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Poster Box with Badges
            Container(
              height: posterHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Poster Visual Artwork
                  CustomPosterArt(
                    theme: movie.posterTheme,
                    title: movie.title,
                    borderRadius: BorderRadius.circular(8),
                  ),

                  // Top-Left Rank Badge (if provided)
                  if (movie.rank != null)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: _buildRankBadge(movie.rank!),
                    ),

                  // Top-Right Language Pill
                  Positioned(
                    top: 4,
                    right: 4,
                    child: _buildLanguageBadge(movie.language),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),

            // Movie Title
            Text(
              movie.title,
              style: const TextStyle(
                color: Color(0xFFE0E0E0),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRankBadge(int rank) {
    Color badgeColor;
    switch (rank) {
      case 1:
        badgeColor = const Color(0xFFE91E63); // Hot Pink
        break;
      case 2:
        badgeColor = const Color(0xFFFF6D00); // Vivid Orange
        break;
      case 3:
        badgeColor = const Color(0xFFFFB300); // Amber / Gold
        break;
      default:
        badgeColor = const Color(0xFF00BCD4); // Cyan
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8),
          bottomRight: Radius.circular(6),
        ),
        boxShadow: [
          BoxShadow(
            color: badgeColor.withOpacity(0.5),
            blurRadius: 4,
            offset: const Offset(1, 1),
          ),
        ],
      ),
      child: Text(
        '$rank',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          height: 1.0,
        ),
      ),
    );
  }

  Widget _buildLanguageBadge(String language) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.68),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: Colors.white.withOpacity(0.15),
          width: 0.5,
        ),
      ),
      child: Text(
        language,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          height: 1.0,
        ),
      ),
    );
  }
}
