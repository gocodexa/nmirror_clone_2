import 'dart:async';
import 'package:flutter/material.dart';
import '../ads/ad_manager.dart';
import '../ads/interstitial_ad_widget.dart';
import '../ads/native_ad_widget.dart';
import '../core/colors.dart';
import '../core/images.dart';
import '../repository/launcher_helper.dart';
import 'movie_home_screen.dart';

class MovieOnboardingScreen extends StatefulWidget {
  const MovieOnboardingScreen({super.key, this.showAppOpenAd = false});

  /// true only when the app is launched (2nd launch onwards).
  /// false when coming from the profile form in the same session.
  final bool showAppOpenAd;


  @override
  State<MovieOnboardingScreen> createState() => _MovieOnboardingScreenState();
}

class _MovieOnboardingScreenState extends State<MovieOnboardingScreen> {
  int _currentPage = 0;
  bool _isLoading = true;
  Timer? _loaderTimer;

  static const Color primaryColor = AppColors.primary;
  static const Color backgroundColor = Color(0xFFF7F9FC);

  @override
  void initState() {
    super.initState();
    _startLoader();

    if (widget.showAppOpenAd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        AdManager.instance.showSplashAppOpen(
          onDone: () async {},
          timeout: const Duration(seconds: 5),
        );
      });
    }
  }
  void _startLoader() {
    _loaderTimer?.cancel();
    setState(() => _isLoading = true);

    _loaderTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _isLoading = false);
    });
  }

  final List<Map<String, String>> _pages = [
    {
      'eyebrow': 'DISCOVER YOUR NEXT WATCH',
      'title': 'Movies & Series, One Place',
      'description':
      'Explore a huge collection of movies, web series, anime '
          'and shows across every genre. Browse trending titles, '
          'new releases and top rated picks without searching '
          'through endless apps.',
      'image': AppImage.onBoarding1,
    },
    {
      'eyebrow': 'STREAM ANYTIME',
      'title': 'Watch in Your Language',
      'description':
      'Enjoy your favorite titles in Hindi, English and more. '
          'Pick a dubbed or original version and start streaming '
          'instantly, anywhere and on any device.',
      'image': AppImage.onBoarding2,
    },
    {
      'eyebrow': 'SMART SUGGESTIONS',
      'title': 'Picks Made Just for You',
      'description':
      'Get recommendations based on the genres you love. '
          'Check ratings, trailers and details before you hit play, '
          'and always find something worth watching.',
      'image': AppImage.onBoarding3,
    },
    {
      'eyebrow': 'YOUR WATCHLIST',
      'title': 'Never Lose Your Place',
      'description':
      'Continue watching right where you left off. '
          'Save movies and series to your list and keep track of '
          'every episode, so the next binge is always ready.',
      'image': AppImage.onBoarding4,
    },
    {
      'eyebrow': 'READY FOR THE SHOW',
      'title': 'Your Movie Night Starts Here',
      'description':
      'Discover blockbusters, binge-worthy series, anime and '
          'short videos in one app. Grab your popcorn and get ready '
          'for unlimited entertainment.',
      'image': AppImage.onBoarding5,
    },
  ];

  void _nextPage() {
    if (_isLoading) return; // safety guard

    // Step 3 -> Step 4: show interstitial ad.
    if (_currentPage == 2) {
      debugPrint("show interstitial ad");
      InterstitialAdManager.showAd(
        onAdClosed: () {
          if (!mounted) return;
          setState(() => _currentPage = 3);
          _startLoader();
        },
      );
      return;
    }

    // Step 5: finish onboarding.
    if (_currentPage == _pages.length - 1) {
      _onDone();
      return;
    }

    // All other steps (Step 1 -> 2, Step 2 -> 3, Step 4 -> 5): show Qureka!
    InterstitialAdManager.showQureka(
      onDone: () {
        if (!mounted) return;
        setState(() => _currentPage++);
        _startLoader();
      },
    );
  }

  void _onDone() {
    // Show interstitial ad before opening HomePage.
    InterstitialAdManager.showAd(
      onAdClosed: () {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const MovieHomeScreen(),
          ),
        );
      },
    );
  }

  void _showSetDefaultLauncherDialog(BuildContext context, {required VoidCallback onDone}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: const Color(0xFF1E293B),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF00DC82).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.apps_rounded,
                  size: 32,
                  color: Color(0xFF00DC82),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Set as Default Launcher',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'To use this app as your home screen, Android needs you to choose it as the default Home app. Tap Agree and select this app.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFFB0BEC5),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00DC82),
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    await LauncherHelper.requestDefaultLauncher();
                    final isNowDefault = await LauncherHelper.isDefaultLauncher();
                    if (isNowDefault) {
                      onDone();
                    }
                  },
                  child: const Text(
                    'Agree',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  // Do not navigate. User remains on onboarding screen.
                },
                child: const Text(
                  'Maybe later',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _loaderTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_currentPage];

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Onboarding content
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxHeight < 420;

                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 16 : 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 12),

                        // Next / Get Started button on right
                        SizedBox(
                          height: 40,
                          width: double.infinity,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: IgnorePointer(
                              ignoring: _isLoading,
                              child: TextButton(
                                onPressed: _isLoading ? null : _nextPage,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8),
                                  foregroundColor: AppColors.primary,
                                  disabledForegroundColor: Colors.grey,
                                ),
                                child: TweenAnimationBuilder<Color?>(
                                  duration: const Duration(milliseconds: 300),
                                  tween: ColorTween(
                                    end: _isLoading
                                        ? Colors.grey
                                        : AppColors.primary,
                                  ),
                                  builder: (context, color, _) {
                                    return _currentPage == _pages.length - 1
                                        ? Text(
                                      'Get Started',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: color,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                        : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Next',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: color,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 20,
                                          color: color,
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Same image area for all steps
                        Expanded(
                          child: Center(
                            child: SizedBox(
                              width: double.infinity,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image.asset(
                                  page['image'] ?? "",
                                  fit: BoxFit.fill,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.1),
                                        borderRadius:
                                        BorderRadius.circular(20),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          Icons.movie_rounded,
                                          size: isCompact ? 52 : 72,
                                          color: primaryColor,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: isCompact ? 12 : 16),

                        // Centered title
                        Text(
                          page['title']!,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isCompact ? 18 : 21,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            color: const Color(0xFF172033),
                            letterSpacing: -0.2,
                          ),
                        ),

                        SizedBox(height: isCompact ? 4 : 6),

                        // Centered description
                        Text(
                          page['description']!,
                          textAlign: TextAlign.center,
                          maxLines: isCompact ? 3 : 4,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isCompact ? 12 : 13.5,
                            height: 1.4,
                            color: const Color(0xFF697386),
                          ),
                        ),

                        SizedBox(height: isCompact ? 8 : 12),

                        // Page indicators
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            _pages.length,
                                (index) => AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 6,
                              width: _currentPage == index ? 22 : 6,
                              decoration: BoxDecoration(
                                color: _currentPage == index
                                    ? primaryColor
                                    : const Color(0xFFD5DCE6),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: isCompact ? 8 : 12),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Native ad (refreshes on every step to show different ads)
            SizedBox(
              height: 250,
              child: Center(
                child: NativeAdWidget(
                  key: ValueKey('onboarding_step_ad_$_currentPage'),
                  isVideo: true,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}