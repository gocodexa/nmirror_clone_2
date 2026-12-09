
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nmirror_movie_clone_2/core/colors.dart';

import '../repository/shared_pref.dart';
import 'movie_onboarding.dart';
import 'movie_profile_view.dart';
import '../ads/ad_manager.dart';

class EntryGateScreen extends StatefulWidget {
  const EntryGateScreen({super.key});

  @override
  State<EntryGateScreen> createState() => _EntryGateScreenState();
}

class _EntryGateScreenState extends State<EntryGateScreen>
    with SingleTickerProviderStateMixin {

  static const String _logoAsset =
      'assets/Neon_Green_Film_Reel.png';

  static const Color _background = Colors.black;
  static const Color _green = Colors.pink;

  /// Minimum time the splash must stay visible (branding display)
  static const Duration _minLoader = Duration(seconds: 3);

  late final AnimationController _controller;

  /// Whether we have already navigated away (guard against double-navigate)
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    // 1. Wait for the minimum splash duration first (branding).
    await Future<void>.delayed(_minLoader);

    // 2. Show the app-open ad.
    //    Navigation ONLY happens inside [onDone] — which fires when:
    //      a) The user closes/dismisses the ad.
    //      b) No ad was available (fires immediately).
    //      c) The ad failed to show (fires immediately).
    //    We do NOT set any external timeout here so the ad is NEVER
    //    dismissed programmatically — the user must close it themselves.
    try {
      await AdManager.instance.showSplashAppOpen(
        onDone: _navigateNext,
        // Large timeout only for the ad LOAD phase, not the show phase.
        // Once shown, the ad stays until the user closes it.
        timeout: const Duration(seconds: 10),
      );
    } catch (_) {
      // If showSplashAppOpen itself throws for any reason, navigate anyway.
      _navigateNext();
    }
  }

  /// Navigate to the next screen. Called only after the ad is dismissed
  /// (or skipped if no ad was available).
  Future<void> _navigateNext() async {
    if (_navigated) return;
    _navigated = true;

    final bool completed =
        await ProfileStorage.isCompleted().catchError((_) => false);

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => completed
            ? const MovieOnboardingScreen()
            : const MovieProfileFormView(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [

          // Background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 1.15,
                colors: [
                  Color(0xFF17241D),
                  Color(0xFF111216),
                  Color(0xFF090A0D),
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),

          // Top ambient green glow
          Positioned(
            top: -130,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _green.withValues(alpha: 0.07),
                boxShadow: [
                  BoxShadow(
                    color: _green.withValues(alpha: 0.12),
                    blurRadius: 120,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),

          // Bottom ambient glow
          Positioned(
            bottom: -160,
            right: -100,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _green.withValues(alpha: 0.05),
                boxShadow: [
                  BoxShadow(
                    color: _green.withValues(alpha: 0.10),
                    blurRadius: 110,
                    spreadRadius: 40,
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [

                // Top brand label
                Padding(
                  padding: const EdgeInsets.only(top: 35),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.045),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: _green,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: _green,
                                    blurRadius: 7,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 9),
                            const Text(
                              'YOUR ENTERTAINMENT DESTINATION',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 9,
                                letterSpacing: 2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Center logo and cinematic branding
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [

                        // Animated logo glow
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            final pulse = 1 +
                                (math.sin(
                                  _controller.value * 2 * math.pi,
                                ) * 0.015);

                            return Transform.scale(
                              scale: pulse,
                              child: Container(
                                width: 265,
                                height: 265,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _green.withValues(alpha: 0.12),
                                      blurRadius: 65,
                                      spreadRadius: 12,
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [

                                    // Outer circular ring
                                    Container(
                                      width: 250,
                                      height: 250,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _green.withValues(
                                            alpha: 0.12,
                                          ),
                                          width: 1,
                                        ),
                                      ),
                                    ),

                                    // Logo
                                    Image.asset(
                                      _logoAsset,
                                      width: 230,
                                      height: 230,color: AppColors.primary,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) {
                                        return const Icon(
                                          Icons.movie_creation_rounded,
                                          size: 100,
                                          color: _green,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 32),

                        // Main tagline
                        const Text(
                          'YOUR NEXT STORY',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.5,
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          'STARTS HERE.',
                          style: TextStyle(
                            color: _green,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.5,
                          ),
                        ),

                        const SizedBox(height: 17),

                        Text(
                          'Movies  •  Series  •  Entertainment',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.48),
                            fontSize: 12,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom loading section
                Padding(
                  padding: EdgeInsets.only(
                    bottom: screenHeight < 700 ? 30 : 55,
                  ),
                  child: Column(
                    children: [

                      // Animated dotted loader
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return CustomPaint(
                            size: const Size(48, 48),
                            painter: FadingDotsPainter(
                              progress: _controller.value,
                              dotCount: 12,
                              dotRadius: 2.8,
                              circleRadius: 17,
                              color: _green,
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 13),

                      const Text(
                        'PREPARING YOUR EXPERIENCE',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Bottom decorative line
                      Container(
                        width: 35,
                        height: 3,
                        decoration: BoxDecoration(
                          color: _green,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: _green.withValues(alpha: 0.5),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),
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
}

// Circular animated loading dots
class FadingDotsPainter extends CustomPainter {
  final double progress;
  final int dotCount;
  final double dotRadius;
  final double circleRadius;
  final Color color;

  FadingDotsPainter({
    required this.progress,
    required this.dotCount,
    required this.dotRadius,
    required this.circleRadius,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    for (int i = 0; i < dotCount; i++) {
      final angle = (2 * math.pi * i / dotCount) -
          (2 * math.pi * progress);

      final dx = center.dx + circleRadius * math.cos(angle);
      final dy = center.dy + circleRadius * math.sin(angle);

      final opacity = ((i / dotCount) * 0.8 + 0.2)
          .clamp(0.0, 1.0);

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      canvas.drawCircle(
        Offset(dx, dy),
        dotRadius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant FadingDotsPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color;
  }
}
