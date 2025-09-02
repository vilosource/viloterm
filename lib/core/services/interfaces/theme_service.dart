import 'dart:async';
import 'package:flutter/material.dart';

/// Interface for theme management service
abstract class IThemeService {
  /// Stream of theme changes
  Stream<ThemeData> get themeChanges;
  
  /// Current theme data
  ThemeData get currentTheme;
  
  /// Current theme mode
  ThemeMode get themeMode;
  
  /// Set the active theme by ID
  Future<void> setTheme(String themeId);
  
  /// Set the theme mode (light, dark, system)
  Future<void> setThemeMode(ThemeMode mode);
  
  /// Register a custom theme
  Future<void> registerTheme(String id, ThemeData theme);
  
  /// Get list of available theme IDs
  List<String> getAvailableThemes();
  
  /// Check if a theme is registered
  bool isThemeRegistered(String themeId);
}