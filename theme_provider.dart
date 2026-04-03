import 'package:flutter/material.dart';
import '../services/theme_service.dart';

/// Provider for managing theme state throughout the application
/// Handles theme switching and persistence
class ThemeProvider extends ChangeNotifier {
  final ThemeService _themeService;

  ThemeMode _themeMode = ThemeMode.system;
  bool _isLoading = false;

  ThemeProvider(this._themeService);

  // Getters
  ThemeMode get themeMode => _themeMode;
  bool get isLoading => _isLoading;
  ThemeData get lightTheme => _themeService.getLightTheme();
  ThemeData get darkTheme => _themeService.getDarkTheme();

  /// Initialize and load saved theme preference
  Future<void> loadTheme() async {
    _isLoading = true;
    notifyListeners();

    try {
      _themeMode = await _themeService.getTheme();
    } catch (e) {
      // Default to system theme if loading fails
      _themeMode = ThemeMode.system;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Set and persist theme mode
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;

    _themeMode = mode;
    notifyListeners();

    try {
      await _themeService.setTheme(mode);
    } catch (e) {
      // Revert on error
      await loadTheme();
    }
  }

  /// Toggle between light and dark mode
  Future<void> toggleTheme() async {
    final newMode = _themeMode == ThemeMode.light 
        ? ThemeMode.dark 
        : ThemeMode.light;
    await setThemeMode(newMode);
  }

  /// Check if current theme is dark
  bool isDarkMode(BuildContext context) {
    if (_themeMode == ThemeMode.system) {
      return MediaQuery.of(context).platformBrightness == Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }
}
