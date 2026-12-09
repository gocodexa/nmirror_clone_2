import 'package:flutter/material.dart';
import '../models/movie_data.dart';
import 'custom_poster_art.dart';

class HeroFeaturedBanner extends StatelessWidget {
  final VoidCallback? onPlayTrailer;
  final ValueChanged<MovieItem>? onSelectMovie;

  const HeroFeaturedBanner({
    super.key,
    this.onPlayTrailer,
    this.onSelectMovie,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main Visual Showcase Stage
        SizedBox(
          height: 250,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Rich Crimson & Golden Vignette Backdrop
              Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.2, -0.1),
                    radius: 1.1,
                    colors: [
                      Color(0xFF6B121C),
                      Color(0xFF450912),
                      Color(0xFF22050A),
                      Color(0xFF111216),
                    ],
                    stops: [0.0, 0.45, 0.8, 1.0],
                  ),
                ),
              ),

              // Royal Golden Throne & Architecture Details
              CustomPaint(
                painter: _ThroneBackdropPainter(),
              ),

              // Character & Golden Title Composition
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      // Ruler character silhouette / icon
                      Expanded(
                        flex: 11,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: _buildRulerFigure(),
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Golden "KHALIFA" Title Typography
                      Expanded(
                        flex: 13,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: _buildKhalifaTitle(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom gradient to blend seamlessly into cards
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 50,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        const Color(0xFF111216).withOpacity(0.95),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Floating Bottom Featured Cards (Khalifa with Green Play Button & Clayface peeking)
        Transform.translate(
          offset: const Offset(0, -14),
          child: SizedBox(
            height: 72,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: SampleData.featuredTrailers.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final movie = SampleData.featuredTrailers[index];
                final isPrimary = index == 0;
                return _buildTrailerCard(context, movie, isPrimary);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRulerFigure() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Golden throne chair silhouette
        Container(
          width: 150,
          height: 190,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFD700), Color(0xFFB8860B), Color(0xFF5D4037)],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(50),
              topRight: Radius.circular(50),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFD700).withOpacity(0.25),
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(5.0),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF4A0812),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(46),
                  topRight: Radius.circular(46),
                ),
              ),
            ),
          ),
        ),

        // Navy Blue Suited Figure
        Positioned(
          bottom: 10,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Head & Hair
              Container(
                width: 32,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFD7CCC8),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Hair
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 14,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFF1A1A1A),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    // Beard
                    Positioned(
                      bottom: 0,
                      left: 4,
                      right: 4,
                      height: 12,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF262626),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              // Navy Blue 3-piece Suit Body
              Container(
                width: 90,
                height: 105,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF1A237E), Color(0xFF0D1642), Color(0xFF070B24)],
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.6),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // White shirt V-neck
                    Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        width: 22,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(10),
                            bottomRight: Radius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    // Royal golden watch / ring detail
                    Positioned(
                      bottom: 24,
                      left: 8,
                      child: Container(
                        width: 10,
                        height: 6,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKhalifaTitle() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "THE RULER" arched tagline
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 1,
              color: const Color(0xFFFFD700),
            ),
            const SizedBox(width: 4),
            const Text(
              'THE RULER',
              style: TextStyle(
                color: Color(0xFFFFE082),
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 14,
              height: 1,
              color: const Color(0xFFFFD700),
            ),
          ],
        ),
        const SizedBox(height: 2),

        // "KHALIFA" 3D embossed Gold title
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF9C4),
              Color(0xFFFFD54F),
              Color(0xFFFFB300),
              Color(0xFFB8860B),
            ],
            stops: [0.0, 0.35, 0.7, 1.0],
          ).createShader(bounds),
          child: const Text(
            'KHALIFA',
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              fontFamily: 'serif',
              letterSpacing: 1.5,
              height: 1.0,
              shadows: [
                Shadow(
                  color: Colors.black,
                  offset: Offset(2, 3),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 5),

        // Subtitle: VENGEANCE WILL BE WRITTEN IN GOLD
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: const Text(
            'VENGEANCE WILL BE WRITTEN IN GOLD',
            style: TextStyle(
              color: Color(0xFFFFD54F),
              fontSize: 6.8,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrailerCard(BuildContext context, MovieItem movie, bool isPrimary) {
    return GestureDetector(
      onTap: () => onSelectMovie?.call(movie),
      child: Container(
        width: isPrimary ? 250 : 210,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2028).withOpacity(0.92),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.12),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Thumbnail
            SizedBox(
              width: 42,
              height: 54,
              child: CustomPosterArt(
                theme: movie.posterTheme,
                title: movie.title,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(width: 10),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    movie.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.album_outlined,
                        size: 13,
                        color: Color(0xFF9E9E9E),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '| ${movie.year} | ${movie.genre}',
                          style: const TextStyle(
                            color: Color(0xFF9E9E9E),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Neon Green Circular Play Button (only on active card)
            if (isPrimary) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onPlayTrailer,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D26A),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00D26A).withOpacity(0.5),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: Color(0xFF0A1F13),
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ThroneBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final goldGlow = Paint()
      ..color = const Color(0xFFFFD700).withOpacity(0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);

    canvas.drawCircle(Offset(size.width * 0.35, size.height * 0.4), 60, goldGlow);

    // Decorative crown / royal motif in background
    final crownPaint = Paint()
      ..color = const Color(0xFFFFD700).withOpacity(0.08)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final cx = size.width * 0.35;
    final cy = size.height * 0.15;
    path.moveTo(cx - 30, cy + 15);
    path.lineTo(cx - 20, cy);
    path.lineTo(cx, cy + 8);
    path.lineTo(cx + 20, cy);
    path.lineTo(cx + 30, cy + 15);
    canvas.drawPath(path, crownPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
