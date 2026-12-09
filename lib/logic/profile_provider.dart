import 'package:flutter/material.dart';

/// Replaces SportsProfileProvider.
/// NOTE: copy your real `countries` and `languages` lists from the old
/// SportsProfileProvider (the ones below are only placeholders).
class MovieProfileProvider extends ChangeNotifier {
  // ── Static data ───────────────────────────────────────────────────────────
  static const List<Map<String, String>> countries = [
    {'name': 'India', 'flag': '🇮🇳', 'code': 'IN'},
    {'name': 'USA', 'flag': '🇺🇸', 'code': 'US'},
    {'name': 'UK', 'flag': '🇬🇧', 'code': 'GB'},
    {'name': 'Germany', 'flag': '🇩🇪', 'code': 'DE'},
    {'name': 'France', 'flag': '🇫🇷', 'code': 'FR'},
    {'name': 'Spain', 'flag': '🇪🇸', 'code': 'ES'},
    {'name': 'Italy', 'flag': '🇮🇹', 'code': 'IT'},
    {'name': 'Brazil', 'flag': '🇧🇷', 'code': 'BR'},
    {'name': 'Australia', 'flag': '🇦🇺', 'code': 'AU'},
    {'name': 'Canada', 'flag': '🇨🇦', 'code': 'CA'},
    {'name': 'Russia', 'flag': '🇷🇺', 'code': 'RU'},
    {'name': 'Japan', 'flag': '🇯🇵', 'code': 'JP'},
    {'name': 'China', 'flag': '🇨🇳', 'code': 'CN'},
    {'name': 'Switzerland', 'flag': '🇨🇭', 'code': 'CH'},
    {'name': 'Turkey', 'flag': '🇹🇷', 'code': 'TR'},
    {'name': 'Netherlands', 'flag': '🇳🇱', 'code': 'NL'},
    {'name': 'Portugal', 'flag': '🇵🇹', 'code': 'PT'},
    {'name': 'Argentina', 'flag': '🇦🇷', 'code': 'AR'},
    {'name': 'Mexico', 'flag': '🇲🇽', 'code': 'MX'},

  ];

  static const List<Map<String, dynamic>> languages = [
    {'name': 'English', 'icon': Icons.language, 'code': 'en'},
    {'name': 'German', 'icon': Icons.translate, 'code': 'de'},
    {'name': 'French', 'icon': Icons.g_translate, 'code': 'fr'},
    {'name': 'Spanish', 'icon': Icons.language, 'code': 'es'},
    {'name': 'Italian', 'icon': Icons.translate, 'code': 'it'},
    {'name': 'Russian', 'icon': Icons.g_translate, 'code': 'ru'},
    {'name': 'Arabic', 'icon': Icons.language, 'code': 'ar'},
    {'name': 'Turkish', 'icon': Icons.translate, 'code': 'tr'},
    {'name': 'Portuguese', 'icon': Icons.g_translate, 'code': 'pt'},
    {'name': 'Japanese', 'icon': Icons.translate, 'code': 'ja'},
    {'name': 'Chinese', 'icon': Icons.g_translate, 'code': 'zh'},
  ];

  /// Movie types (used by the last step)
  static const List<Map<String, dynamic>> movieTypes = [
    {'name': 'Action', 'icon': Icons.flash_on_rounded},
    {'name': 'Comedy', 'icon': Icons.sentiment_very_satisfied_rounded},
    {'name': 'Drama', 'icon': Icons.theater_comedy_rounded},
    {'name': 'Romance', 'icon': Icons.favorite_rounded},
    {'name': 'Horror', 'icon': Icons.nightlight_round},
    {'name': 'Thriller', 'icon': Icons.visibility_rounded},
    {'name': 'Sci-Fi', 'icon': Icons.rocket_launch_rounded},
    {'name': 'Fantasy', 'icon': Icons.auto_awesome_rounded},
    {'name': 'Animation', 'icon': Icons.animation_rounded},
    {'name': 'Crime', 'icon': Icons.gavel_rounded},
    {'name': 'Adventure', 'icon': Icons.explore_rounded},
    {'name': 'Mystery', 'icon': Icons.search_rounded},
    {'name': 'Anime', 'icon': Icons.movie_filter_rounded},
    {'name': 'Documentary', 'icon': Icons.videocam_rounded},
  ];

  static const int minMovieTypes = 3;

  // ── State ─────────────────────────────────────────────────────────────────
  int _currentStep = 0;
  String? _currentStepError;

  String? selectedCountry;
  String? selectedLanguage;
  String? selectedAge;
  String? selectedGender;
  final Set<String> selectedMovieTypes = {};

  int get currentStep => _currentStep;
  String? get currentStepError => _currentStepError;

  Map<String, dynamic> get profile => {
    'country': selectedCountry,
    'language': selectedLanguage,
    'age': selectedAge,
    'gender': selectedGender,
    'movieTypes': selectedMovieTypes.toList(),
  };

  // ── Selection ─────────────────────────────────────────────────────────────
  void selectCountry(String v) {
    selectedCountry = v;
    _clearError();
  }

  void selectLanguage(String v) {
    selectedLanguage = v;
    _clearError();
  }

  void selectAge(String v) {
    selectedAge = v;
    _clearError();
  }

  void selectGender(String v) {
    selectedGender = v;
    _clearError();
  }

  void toggleMovieType(String name, bool selected) {
    if (selected) {
      selectedMovieTypes.add(name);
    } else {
      selectedMovieTypes.remove(name);
    }
    _clearError();
  }

  void _clearError() {
    _currentStepError = null;
    notifyListeners();
  }

  // ── Steps ─────────────────────────────────────────────────────────────────
  void setStep(int step) {
    if (step < 0 || step > 4) return;
    _currentStep = step;
    _currentStepError = null;
    notifyListeners();
  }

  /// Validates the current step and moves on.
  /// Returns true only when the LAST step (index 4) is completed.
  bool nextStep() {
    final error = _validate(_currentStep);
    if (error != null) {
      _currentStepError = error;
      notifyListeners();
      return false;
    }

    _currentStepError = null;

    if (_currentStep == 4) {
      notifyListeners();
      return true;
    }

    _currentStep++;
    notifyListeners();
    return false;
  }

  String? _validate(int step) {
    switch (step) {
      case 0:
        return selectedCountry == null ? 'Please select your country' : null;
      case 1:
        return selectedLanguage == null ? 'Please select your language' : null;
      case 2:
        return selectedAge == null ? 'Please select your age range' : null;
      case 3:
        return selectedGender == null ? 'Please select your gender' : null;
      case 4:
        return selectedMovieTypes.length < minMovieTypes
            ? 'Please pick at least $minMovieTypes movie types'
            : null;
    }
    return null;
  }
}