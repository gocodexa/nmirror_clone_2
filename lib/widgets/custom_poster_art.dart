import 'package:flutter/material.dart';
import '../models/movie_data.dart';

class CustomPosterArt extends StatelessWidget {
  final PosterTheme theme;
  final String title;
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const CustomPosterArt({
    super.key,
    required this.theme,
    required this.title,
    this.width = double.infinity,
    this.height = double.infinity,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(10);
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        // Responsive scaler: scales any themed poster design seamlessly to any thumbnail or card size
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: 112,
            height: 158,
            child: _buildThemedPoster(),
          ),
        ),
      ),
    );
  }

  Widget _buildThemedPoster() {
    switch (theme) {
      case PosterTheme.clayface:
        return const _ClayfacePoster();
      case PosterTheme.streetFighter:
        return const _StreetFighterPoster();
      case PosterTheme.tumMereHo:
        return const _TumMereHoPoster();
      case PosterTheme.khalifa:
        return const _KhalifaMiniPoster();
      case PosterTheme.loveStory1:
        return const _LoveStoryPoster(
          gradientColors: [Color(0xFF880E4F), Color(0xFF1A000C)],
          subTitle: 'SITAMGAR',
          accentColor: Color(0xFFFF4081),
        );
      case PosterTheme.loveStory2:
        return const _LoveStoryPoster(
          gradientColors: [Color(0xFF4A148C), Color(0xFF0F001E)],
          subTitle: 'DHADAK 2',
          accentColor: Color(0xFFE040FB),
        );
      case PosterTheme.action:
      case PosterTheme.thriller:
        return _GenericArtPoster(
          title: title,
          isAction: theme == PosterTheme.action,
        );
    }
  }
}

/// Clayface Poster: Stark white background, crimson red mask silhouette, bold typography
class _ClayfacePoster extends StatelessWidget {
  const _ClayfacePoster();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF0F0EE),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDFDFD), Color(0xFFE5E5E2)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Dramatic red face silhouette on left
          Positioned(
            top: -15,
            left: -20,
            right: 0,
            bottom: 60,
            child: CustomPaint(
              painter: _ClayfaceMaskPainter(),
            ),
          ),
          // Subtle top gradient shadow
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 40,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.55),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Center title logo
          Positioned(
            left: 6,
            right: 6,
            bottom: 45,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'LOOK FEAR IN THE FACE',
                    style: TextStyle(
                      color: Color(0xFF757575),
                      fontSize: 5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFF00ACC1),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Text(
                        'CLAYFACE',
                        style: TextStyle(
                          color: Color(0xFFB71C1C),
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          fontFamily: 'serif',
                        ),
                      ),
                    ],
                  ),
                ),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'ONLY IN THEATERS',
                    style: TextStyle(
                      color: Color(0xFF616161),
                      fontSize: 4.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Bottom crimson skyline/drip
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 38,
            child: CustomPaint(
              painter: _RedSilhouettePainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClayfaceMaskPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC62828)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width * 0.45, 0);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.35,
      size.width * 0.25,
      size.height * 0.55,
    );
    path.quadraticBezierTo(
      size.width * 0.05,
      size.height * 0.75,
      0,
      size.height * 0.85,
    );
    path.close();

    canvas.drawPath(path, paint);

    // Eye cut-out
    final eyePaint = Paint()
      ..color = const Color(0xFFF5F5F3)
      ..style = PaintingStyle.fill;
    final eyePath = Path();
    eyePath.moveTo(size.width * 0.15, size.height * 0.22);
    eyePath.quadraticBezierTo(
      size.width * 0.26,
      size.height * 0.19,
      size.width * 0.35,
      size.height * 0.25,
    );
    eyePath.quadraticBezierTo(
      size.width * 0.26,
      size.height * 0.28,
      size.width * 0.15,
      size.height * 0.22,
    );
    canvas.drawPath(eyePath, eyePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RedSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB71C1C)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, size.height * 0.4);
    path.lineTo(size.width * 0.35, size.height * 0.35);
    // Center figure standing
    path.lineTo(size.width * 0.45, size.height * 0.1);
    path.lineTo(size.width * 0.55, size.height * 0.1);
    path.lineTo(size.width * 0.65, size.height * 0.35);
    path.lineTo(size.width, size.height * 0.45);
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Street Fighter Poster: Fiery yellow/orange combat art
class _StreetFighterPoster extends StatelessWidget {
  const _StreetFighterPoster();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.0, -0.2),
          radius: 0.9,
          colors: [
            Color(0xFFFFEA00),
            Color(0xFFFF6D00),
            Color(0xFFDD2C00),
            Color(0xFF260500),
          ],
          stops: [0.0, 0.45, 0.75, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Dynamic energy slashes
          CustomPaint(
            painter: _FighterSlashesPainter(),
          ),
          // Subtle top gradient
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 35,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                ),
              ),
            ),
          ),
          // Tagline top
          Positioned(
            top: 22,
            left: 8,
            child: Transform.rotate(
              angle: -0.2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.red.shade900.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'READY... FIGHT!',
                    style: TextStyle(
                      color: Color(0xFFFFD54F),
                      fontSize: 5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Center combat icon silhouette
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Icon(
                  Icons.sports_mma_rounded,
                  size: 44,
                  color: Colors.black.withOpacity(0.78),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          // Bottom Title: Street Fighter style
          Positioned(
            bottom: 8,
            left: 6,
            right: 6,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: -0.05,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'STREET',
                            style: TextStyle(
                              color: Color(0xFFFFEA00),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 1.0,
                              height: 0.95,
                            ),
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'FIGHTER',
                            style: TextStyle(
                              color: Color(0xFFFF3D00),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 1.2,
                              height: 0.95,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '04 16',
                    style: TextStyle(
                      color: Color(0xFFFFD54F),
                      fontSize: 6,
                      fontWeight: FontWeight.bold,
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
}

class _FighterSlashesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(size.width * 0.1, size.height * 0.2);
    path.lineTo(size.width * 0.8, size.height * 0.6);
    path.moveTo(size.width * 0.3, size.height * 0.7);
    path.lineTo(size.width * 0.9, size.height * 0.3);
    canvas.drawPath(path, paint);

    // Blue energy spark in bottom left
    final sparkPaint = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.7)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(
      Offset(size.width * 0.2, size.height * 0.75),
      14,
      sparkPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tum Mere Ho Poster: Romantic cyan / starry sky atmosphere with glowing love motif
class _TumMereHoPoster extends StatelessWidget {
  const _TumMereHoPoster();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE0F7FA),
            Color(0xFF4DD0E1),
            Color(0xFF00838F),
            Color(0xFF00363A),
            Color(0xFF041419),
          ],
          stops: [0.0, 0.25, 0.5, 0.75, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Sun rays / heavenly light
          CustomPaint(
            painter: _RomanticRaysPainter(),
          ),
          // Top subtle shadow
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 35,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.55), Colors.transparent],
                ),
              ),
            ),
          ),
          // Romantic title: "Tum Mere Ho..."
          Positioned(
            top: 28,
            left: 8,
            right: 8,
            child: Column(
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Tum',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      fontFamily: 'serif',
                      shadows: [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(4, -3),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Mere Ho...',
                      style: TextStyle(
                        color: Color(0xFFE0F7FA),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                        fontFamily: 'serif',
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 14,
                  height: 1,
                  color: Colors.white70,
                ),
              ],
            ),
          ),
          // Romantic couple silhouette
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 75,
            child: Center(
              child: Icon(
                Icons.favorite_rounded,
                size: 48,
                color: const Color(0xFFE0F7FA).withOpacity(0.4),
              ),
            ),
          ),
          // Bottom subtle date badge
          Positioned(
            bottom: 8,
            left: 4,
            right: 4,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '22ND OCTOBER 2026',
                    style: TextStyle(
                      color: Color(0xFF80DEEA),
                      fontSize: 5.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RomanticRaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.18)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 5; i++) {
      final path = Path();
      path.moveTo(size.width * 0.5, 0);
      path.lineTo(size.width * (0.1 + i * 0.2), size.height);
      path.lineTo(size.width * (0.18 + i * 0.2), size.height);
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Khalifa Mini Poster Thumbnail
class _KhalifaMiniPoster extends StatelessWidget {
  const _KhalifaMiniPoster();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF5A0F1D),
            Color(0xFF2A060E),
            Color(0xFF120306),
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Icon(
              Icons.chair_alt_rounded,
              size: 32,
              color: const Color(0xFFFFD700).withOpacity(0.6),
            ),
          ),
          Positioned(
            bottom: 6,
            left: 4,
            right: 4,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'KHALIFA',
                    style: TextStyle(
                      color: Color(0xFFFFD700),
                      fontSize: 7,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Love Story Poster
class _LoveStoryPoster extends StatelessWidget {
  final List<Color> gradientColors;
  final String subTitle;
  final Color accentColor;

  const _LoveStoryPoster({
    required this.gradientColors,
    required this.subTitle,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: gradientColors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 20,
            left: 0,
            right: 0,
            child: Icon(
              Icons.favorite_rounded,
              size: 40,
              color: accentColor.withOpacity(0.3),
            ),
          ),
          Positioned(
            bottom: 12,
            left: 6,
            right: 6,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    subTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 20,
                  height: 1.5,
                  color: accentColor.withOpacity(0.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Generic Art Poster for Action / Thriller
class _GenericArtPoster extends StatelessWidget {
  final String title;
  final bool isAction;

  const _GenericArtPoster({
    required this.title,
    this.isAction = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isAction
              ? [const Color(0xFF00695C), const Color(0xFF00251A), Colors.black]
              : [const Color(0xFF311B92), const Color(0xFF12005E), Colors.black],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Icon(
              isAction ? Icons.flash_on_rounded : Icons.local_movies_rounded,
              size: 38,
              color: isAction ? const Color(0xFF64FFDA) : const Color(0xFFB388FF),
            ),
          ),
          Positioned(
            bottom: 8,
            left: 6,
            right: 6,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
