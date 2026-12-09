import 'package:flutter/material.dart';

/// Native ad colors for the phone's light / dark mode.
class NativeAdColors {
  final Color background;
  final Color border;
  final Color shimmerBase;
  final Color shimmerHighlight;

  const NativeAdColors._({
    required this.background,
    required this.border,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  static const NativeAdColors light = NativeAdColors._(
    background: Color(0xFFFFFFFF),
    border: Color(0xFFE6E6EC),
    shimmerBase: Color(0xFFE6E7EC),
    shimmerHighlight: Color(0xFFF6F7FA),
  );

  static const NativeAdColors dark = NativeAdColors._(
    background: Color(0xFF1E1F26),
    border: Color(0xFF2E2F38),
    shimmerBase: Color(0xFF2C2D36),
    shimmerHighlight: Color(0xFF3B3C47),
  );

  static NativeAdColors of(BuildContext context) => light;
}

class Shimmer extends StatelessWidget {
  final Widget child;
  final NativeAdColors colors;

  const Shimmer({
    super.key,
    required this.child,
    this.colors = NativeAdColors.light,
  });

  @override
  Widget build(BuildContext context) {
    // Shimmer disabled for all ads
    return const SizedBox.shrink();
  }
}

class NativeAdPlaceholder extends StatelessWidget {
  final NativeAdColors? colors;

  const NativeAdPlaceholder({super.key, this.colors});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class NativeAdShimmer extends StatelessWidget {
  static const double height = 250;

  final NativeAdColors? colors;

  const NativeAdShimmer({super.key, this.colors});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class RectangleAdShimmer extends StatelessWidget {
  static const double defaultWidth = 300;
  static const double defaultHeight = 250;

  final double width;
  final double height;
  final NativeAdColors? colors;

  const RectangleAdShimmer({
    super.key,
    this.width = defaultWidth,
    this.height = defaultHeight,
    this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class BannerAdShimmer extends StatelessWidget {
  static const double height = 50;

  const BannerAdShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
