import 'package:flutter/material.dart';

enum PosterTheme {
  khalifa,
  clayface,
  streetFighter,
  tumMereHo,
  loveStory1,
  loveStory2,
  action,
  thriller,
}

class MovieItem {
  final String id;
  final String title;
  final String language;
  final int? rank;
  final String year;
  final String genre;
  final PosterTheme posterTheme;
  final Color primaryColor;
  final Color secondaryColor;
  final IconData? icon;

  const MovieItem({
    required this.id,
    required this.title,
    this.language = 'Hindi',
    this.rank,
    this.year = '2026',
    this.genre = 'Action',
    required this.posterTheme,
    this.primaryColor = const Color(0xFFE50914),
    this.secondaryColor = const Color(0xFF1E1E24),
    this.icon,
  });
}

class CategoryItem {
  final String title;
  final IconData icon;
  final List<Color> gradientColors;
  final bool isFilter;

  const CategoryItem({
    required this.title,
    required this.icon,
    required this.gradientColors,
    this.isFilter = false,
  });
}

class SampleData {
  static const List<String> topTabs = [
    'LIVE 1.1',
    'Trending',
    'Movie',
    'Anime',
    'Cricket',
    'TV',
    'Series',
    'Music',
  ];

  static const List<String> trendingSubFilters = [
    'Cinema',
    'Top Movies',
    'Bollywood',
    'Hollywood',
    'South Indian',
    'New Release',
    'Hindi'
  ];

  static const List<CategoryItem> categories = [
    CategoryItem(
      title: 'All',
      icon: Icons.tune,
      gradientColors: [Color(0xFF162325), Color(0xFF1B2E31)],
      isFilter: true,
    ),
    CategoryItem(
      title: 'Action',
      icon: Icons.flash_on_rounded,
      gradientColors: [Color(0xFF142836), Color(0xFF1C3A4D)],
    ),
    CategoryItem(
      title: 'Romance',
      icon: Icons.favorite_rounded,
      gradientColors: [Color(0xFF13362B), Color(0xFF1A4739)],
    ),
    CategoryItem(
      title: 'Comedy',
      icon: Icons.sentiment_very_satisfied_rounded,
      gradientColors: [Color(0xFF382918), Color(0xFF4D371E)],
    ),
    CategoryItem(
      title: 'Horror',
      icon: Icons.nightlight_round,
      gradientColors: [Color(0xFF2E1724), Color(0xFF3F1F31)],
    ),
  ];

  static const List<MovieItem> featuredTrailers = [
    MovieItem(
      id: 'khalifa_feat',
      title: 'Khalifa [Hindi]',
      year: '2026',
      genre: 'Action',
      posterTheme: PosterTheme.khalifa,
      primaryColor: Color(0xFFE5A93B),
      secondaryColor: Color(0xFF3B0B14),
      icon: Icons.military_tech_rounded,
    ),
    MovieItem(
      id: 'clayface_feat',
      title: 'Clayface [Hindi]',
      year: '2026',
      genre: 'Action',
      posterTheme: PosterTheme.clayface,
      primaryColor: Color(0xFFD32F2F),
      secondaryColor: Color(0xFF1C0A0E),
      icon: Icons.masks_rounded,
    ),
  ];

  static const List<MovieItem> trendingMovies = [
    MovieItem(
      id: 'm1',
      title: 'Clayface [Hindi]...',
      language: 'Hindi',
      rank: 1,
      year: '2026',
      genre: 'Action/Thriller',
      posterTheme: PosterTheme.clayface,
      primaryColor: Color(0xFFE91E63),
      secondaryColor: Color(0xFF2B0710),
      icon: Icons.face_retouching_natural_rounded,
    ),
    MovieItem(
      id: 'm2',
      title: 'Street Fighter [Hi...',
      language: 'Hindi',
      rank: 2,
      year: '2026',
      genre: 'Martial Arts',
      posterTheme: PosterTheme.streetFighter,
      primaryColor: Color(0xFFFF6D00),
      secondaryColor: Color(0xFF3E1A00),
      icon: Icons.sports_mma_rounded,
    ),
    MovieItem(
      id: 'm3',
      title: 'Tum Mere Ho [Hi...',
      language: 'Hindi',
      rank: 3,
      year: '2026',
      genre: 'Romance',
      posterTheme: PosterTheme.tumMereHo,
      primaryColor: Color(0xFFFFB300),
      secondaryColor: Color(0xFF00363A),
      icon: Icons.favorite_rounded,
    ),
    MovieItem(
      id: 'm4',
      title: 'Pushpa 2 The Rule',
      language: 'Hindi',
      rank: 4,
      year: '2026',
      genre: 'Action',
      posterTheme: PosterTheme.action,
      primaryColor: Color(0xFF00BCD4),
      secondaryColor: Color(0xFF1A1A24),
      icon: Icons.local_fire_department_rounded,
    ),
    MovieItem(
      id: 'm5',
      title: 'Devara Part 1',
      language: 'Hindi',
      rank: 5,
      year: '2026',
      genre: 'Action/Epic',
      posterTheme: PosterTheme.thriller,
      primaryColor: Color(0xFF9C27B0),
      secondaryColor: Color(0xFF1B0F2A),
      icon: Icons.water_drop_rounded,
    ),
  ];

  static const List<MovieItem> loveStories = [
    MovieItem(
      id: 'ls1',
      title: 'Sitamgar [Hindi]',
      language: 'Hindi',
      year: '2025',
      genre: 'Drama/Romance',
      posterTheme: PosterTheme.loveStory1,
      primaryColor: Color(0xFFFF4081),
      secondaryColor: Color(0xFF33091B),
      icon: Icons.favorite_border_rounded,
    ),
    MovieItem(
      id: 'ls2',
      title: 'Dhadak 2 [Hindi]',
      language: 'Hindi',
      year: '2025',
      genre: 'Romance',
      posterTheme: PosterTheme.loveStory2,
      primaryColor: Color(0xFFE040FB),
      secondaryColor: Color(0xFF1E0D33),
      icon: Icons.volunteer_activism_rounded,
    ),
    MovieItem(
      id: 'ls3',
      title: 'Aashiqui 3 [Hindi]',
      language: 'Hindi',
      year: '2026',
      genre: 'Music/Romance',
      posterTheme: PosterTheme.tumMereHo,
      primaryColor: Color(0xFF00E5FF),
      secondaryColor: Color(0xFF04202C),
      icon: Icons.music_note_rounded,
    ),
    MovieItem(
      id: 'ls4',
      title: 'Tere Ishq Mein',
      language: 'Hindi',
      year: '2026',
      genre: 'Passionate',
      posterTheme: PosterTheme.loveStory1,
      primaryColor: Color(0xFFFF5252),
      secondaryColor: Color(0xFF2D0707),
      icon: Icons.whatshot_rounded,
    ),
  ];
}
