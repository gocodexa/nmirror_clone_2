import 'dart:async';

import 'package:flutter/material.dart';
import '../core/colors.dart';
import '../screens/movie_onboarding.dart';
import 'package:provider/provider.dart';

import '../ads/interstitial_ad_widget.dart';
import '../ads/native_ad_widget.dart';
import '../logic/profile_provider.dart';
import '../repository/shared_pref.dart';


class MovieProfileFormView extends StatefulWidget {
  final bool isEditing;
  final int? initialStep;

  const MovieProfileFormView({
    super.key,
    this.isEditing = false,
    this.initialStep,
  });

  static const Color primary = AppColors.primary;
  static const Color background = AppColors.background;

  @override
  State<MovieProfileFormView> createState() => _MovieProfileFormViewState();
}

class _MovieProfileFormViewState extends State<MovieProfileFormView> {
  int _lastStep = -1;
  bool _isButtonActive = false;
  Timer? _stepDelayTimer;

  void _triggerStepDelay() {
    _stepDelayTimer?.cancel();
    _isButtonActive = false;
    _stepDelayTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isButtonActive = true;
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();

    // App-open ad when the app launches. Skipped when this screen is opened
    // from "Edit profile" (isEditing), so it only shows at app start.

    if (widget.initialStep != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<MovieProfileProvider>().setStep(widget.initialStep!);
        }
      });
    }
  }

  @override
  void dispose() {
    _stepDelayTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MovieProfileProvider>();

    if (p.currentStep != _lastStep) {
      _lastStep = p.currentStep;
      _triggerStepDelay();
    }

    return Scaffold(
      backgroundColor: MovieProfileFormView.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Bar: Close (if editing) & Top-Right Continue Button ──
            Padding(
              padding: const EdgeInsets.only(
                top: 12,
                right: 16,
                left: 16,
                bottom: 8,
              ),
              child: Row(
                children: [
                  if (widget.isEditing)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 24),
                      onPressed: () => Navigator.pop(context),
                      tooltip: 'Cancel',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _isButtonActive
                        ? () => _onNext(context, p.currentStep)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MovieProfileFormView.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:  Colors.grey,
                      disabledForegroundColor: const Color(0xFF8E8E93),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          p.currentStep == 4 ? 'Complete' : 'Next',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _isButtonActive
                                ? Colors.white
                                : const Color(0xFF8E8E93),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          p.currentStep == 4
                              ? Icons.check_rounded
                              : Icons.arrow_forward_rounded,
                          size: 16,
                          color: _isButtonActive
                              ? Colors.white
                              : const Color(0xFF8E8E93),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Step Indicator ──
            _StepIndicator(currentStep: p.currentStep, totalSteps: 5),

            const SizedBox(height: 8),

            // ── Header ──
            _buildStepHeader(p.currentStep),

            const SizedBox(height: 6),

            // ── Step content ──
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                layoutBuilder: (currentChild, previousChildren) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ...previousChildren,
                      if (currentChild != null) currentChild,
                    ],
                  );
                },
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: _buildStepContent(context, p),
              ),
            ),

            const SizedBox(height: 6),

            // ── Error Message ──
            if (p.currentStepError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          p.currentStepError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 8),

            // ── Native Video Ad (refreshes on every step) ──
            NativeAdWidget(
              key: ValueKey('movie_profile_step_video_ad_${p.currentStep}'),
              isVideo: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            ),
          ],
        ),
      ),
    );
  }

  void _onNext(BuildContext context, int step) {
    final provider = context.read<MovieProfileProvider>();

    // Advance / validate. Returns true only when the LAST step (5) is completed.
    final completed = provider.nextStep();
    if (provider.currentStepError != null) {
      return;
    }

    // ───────── STEP 5: Complete → interstitial → navigate ─────────
    if (completed) {
      debugPrint('Movie profile: ${provider.profile}');
      ProfileStorage.setCompleted();
      debugPrint('profile profile: ${provider.profile}');

      void proceed() {
        if (!mounted) return;

        if (widget.isEditing) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Movie profile updated successfully!'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const MovieOnboardingScreen(),
            ),
          );
        }
      }

      InterstitialAdManager.showAd(onAdClosed: proceed);
      return;
    }

    // ───────── STEP 3 → STEP 4: show interstitial ─────────
    if (step == 2 && provider.currentStep == 3) {
      debugPrint('Step 3 completed. Showing interstitial ad.');
      InterstitialAdManager.showAd(
        onAdClosed: () {
          debugPrint('Interstitial closed. Continuing on Step 4.');
        },
      );
      return;
    }

    // ───────── Steps 1, 2, 4: show Qureka on Next press! ─────────
    InterstitialAdManager.showQureka(
      onDone: () {
        debugPrint('Qureka on profile step $step completed.');
      },
    );
  }

  Widget _buildStepHeader(int step) {
    final titles = [
      'Select Your Country',
      'Choose Your Language',
      'Select Your Age Range',
      'Choose Your Gender',
      'Pick Your Favorite Movie Type',
    ];
    final subtitles = [
      'Choose your country to personalize your content',
      'Choose your preferred language for the app',
      'Tell us your age group to tailor your experience',
      'Select your gender for customized insights',
      'Pick at least 3 movie types to curate your feed',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titles[step],
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitles[step],
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent(BuildContext context, MovieProfileProvider p) {
    switch (p.currentStep) {
      case 0:
        return const _CountryStep(key: ValueKey('step_0'));
      case 1:
        return const _LanguageStep(key: ValueKey('step_1'));
      case 2:
        return const _AgeStep(key: ValueKey('step_2'));
      case 3:
        return const _GenderStep(key: ValueKey('step_3'));
      case 4:
        return const _MovieTypeStep(key: ValueKey('step_4'));
      default:
        return const SizedBox.shrink();
    }
  }
}

// ════════════════════════════════════════════════════════════════════
// STEP INDICATOR
// ════════════════════════════════════════════════════════════════════

class _StepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _StepIndicator({
    required this.currentStep,
    this.totalSteps = 5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          for (int i = 0; i < totalSteps; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2.5,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: i <= currentStep
                        ? AppColors.primary
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            GestureDetector(
              onTap: () {
                if (i <= currentStep) {
                  context.read<MovieProfileProvider>().setStep(i);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: i <= currentStep
                        ? AppColors.primary
                        : const Color(0xFFE2E8F0),
                    width: 1.5,
                  ),
                  boxShadow: i == currentStep
                      ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                      : null,
                ),
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: i <= currentStep
                      ? AppColors.primary
                      : const Color(0xFFF1F5F9),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      color: i <= currentStep
                          ? Colors.white
                          : const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// STEP 1: COUNTRY
// ════════════════════════════════════════════════════════════════════

class _CountryStep extends StatelessWidget {
  const _CountryStep({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MovieProfileProvider>();

    return GridView.builder(
      key: const PageStorageKey('country_grid'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.6,
      ),
      itemCount: MovieProfileProvider.countries.length,
      itemBuilder: (context, index) {
        final country = MovieProfileProvider.countries[index];
        final isSelected = p.selectedCountry == country['name'];

        return _SelectionTile(
          flag: country['flag']!,
          title: country['name']!,
          isSelected: isSelected,
          onTap: () {
            context
                .read<MovieProfileProvider>()
                .selectCountry(country['name']!);
          },
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// STEP 2: LANGUAGE
// ════════════════════════════════════════════════════════════════════

class _LanguageStep extends StatelessWidget {
  const _LanguageStep({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MovieProfileProvider>();

    return GridView.builder(
      key: const PageStorageKey('language_grid'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.6,
      ),
      itemCount: MovieProfileProvider.languages.length,
      itemBuilder: (context, index) {
        final lang = MovieProfileProvider.languages[index];
        final isSelected = p.selectedLanguage == lang['name'];

        return _SelectionTile(
          icon: lang['icon'] as IconData,
          title: lang['name'] as String,
          isSelected: isSelected,
          onTap: () {
            context
                .read<MovieProfileProvider>()
                .selectLanguage(lang['name'] as String);
          },
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// SHARED SELECTION TILE (Country / Language)
// ════════════════════════════════════════════════════════════════════

class _SelectionTile extends StatelessWidget {
  final String? flag;
  final IconData? icon;
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectionTile({
    this.flag,
    this.icon,
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : const Color(0xFFE2E8F0),
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ]
              : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            if (flag != null)
              Text(flag!, style: const TextStyle(fontSize: 22))
            else if (icon != null)
              Icon(
                icon,
                size: 22,
                color: isSelected ? AppColors.primary : const Color(0xFF64748B),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color:
                  isSelected ? AppColors.primary : const Color(0xFF334155),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                  isSelected ? AppColors.primary : const Color(0xFFCBD5E1),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// STEP 3: AGE RANGE
// ════════════════════════════════════════════════════════════════════

class _AgeStep extends StatelessWidget {
  const _AgeStep({super.key});

  static const List<Map<String, dynamic>> _ageOptions = [
    {'range': '1–10', 'label': 'Kids', 'icon': Icons.child_care_rounded},
    {'range': '10–15', 'label': 'Teens', 'icon': Icons.skateboarding_rounded},
    {'range': '15–22', 'label': 'Youth', 'icon': Icons.school_rounded},
    {'range': '22–40', 'label': 'Adults', 'icon': Icons.work_rounded},
    {'range': '40+', 'label': 'Senior', 'icon': Icons.self_improvement_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MovieProfileProvider>();

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      itemCount: _ageOptions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final age = _ageOptions[index];
        final isSelected = p.selectedAge == age['range'];

        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            context
                .read<MovieProfileProvider>()
                .selectAge(age['range'] as String);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? AppColors.primary : const Color(0xFFE2E8F0),
                width: isSelected ? 1.8 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    age['icon'] as IconData,
                    color:
                    isSelected ? AppColors.primary : const Color(0xFF64748B),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        age['label'] as String,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? AppColors.primary
                              : const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${age['range']} years',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFFCBD5E1),
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? Center(
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  )
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// STEP 4: GENDER
// ════════════════════════════════════════════════════════════════════

class _GenderStep extends StatelessWidget {
  const _GenderStep({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MovieProfileProvider>();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _GenderCard(
                  label: 'Male',
                  icon: Icons.male_rounded,
                  isSelected: p.selectedGender == 'Male',
                  color: const Color(0xFF3B82F6),
                  onTap: () =>
                      context.read<MovieProfileProvider>().selectGender('Male'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _GenderCard(
                  label: 'Female',
                  icon: Icons.female_rounded,
                  isSelected: p.selectedGender == 'Female',
                  color: const Color(0xFFEC4899),
                  onTap: () => context
                      .read<MovieProfileProvider>()
                      .selectGender('Female'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _GenderCard(
            label: 'Prefer not to say',
            icon: Icons.do_not_disturb_alt_rounded,
            isSelected: p.selectedGender == 'Other',
            color: const Color(0xFF8B5CF6),
            isWide: true,
            onTap: () =>
                context.read<MovieProfileProvider>().selectGender('Other'),
          ),
        ],
      ),
    );
  }
}

class _GenderCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color color;
  final bool isWide;
  final VoidCallback onTap;

  const _GenderCard({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.color,
    this.isWide = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          vertical: isWide ? 14 : 18,
          horizontal: 14,
        ),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ]
              : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isWide
            ? Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? color : const Color(0xFF94A3B8),
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isSelected ? color : const Color(0xFF334155),
              ),
            ),
          ],
        )
            : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected
                    ? color.withValues(alpha: 0.15)
                    : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? color : const Color(0xFF94A3B8),
                size: 28,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isSelected ? color : const Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? color : const Color(0xFFCBD5E1),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// STEP 5: MOVIE TYPES (Multi-select, 2 in a row, minimum 3)
// ════════════════════════════════════════════════════════════════════

class _MovieTypeStep extends StatelessWidget {
  const _MovieTypeStep({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MovieProfileProvider>();
    final total = MovieProfileProvider.movieTypes.length;

    return Column(
      children: [
        // Selection counter
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Choose at least 3 movie types',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: p.selectedMovieTypes.length >= 3
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${p.selectedMovieTypes.length}/$total selected',
                  style: TextStyle(
                    color: p.selectedMovieTypes.length >= 3
                        ? AppColors.primary
                        : const Color(0xFF64748B),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Movie type grid
        Expanded(
          child: GridView.builder(
            key: const PageStorageKey('movie_type_grid'),
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.4,
            ),
            itemCount: total,
            itemBuilder: (context, index) {
              final type = MovieProfileProvider.movieTypes[index];
              final name = type['name'] as String;
              final icon = type['icon'] as IconData;
              final isSelected = p.selectedMovieTypes.contains(name);

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  context
                      .read<MovieProfileProvider>()
                      .toggleMovieType(name, !isSelected);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFFE2E8F0),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                        : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      if (isSelected)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icon,
                              size: 36,
                              color: isSelected
                                  ? AppColors.primary
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppColors.primary
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}