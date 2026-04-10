import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

class AppThemeState {
  final ThemeMode themeMode;
  final Color seedColor;
  final String? wallpaperPath;

  const AppThemeState({
    required this.themeMode,
    required this.seedColor,
    this.wallpaperPath,
  });

  AppThemeState copyWith({
    ThemeMode? themeMode,
    Color? seedColor,
    String? wallpaperPath,
  }) {
    return AppThemeState(
      themeMode: themeMode ?? this.themeMode,
      seedColor: seedColor ?? this.seedColor,
      wallpaperPath: wallpaperPath ?? this.wallpaperPath,
    );
  }
}

class PreferencesService {
  static final PreferencesService instance = PreferencesService._init();
  SharedPreferences? _prefs;
  
  final ValueNotifier<AppThemeState> themeNotifier = ValueNotifier(
    const AppThemeState(themeMode: ThemeMode.system, seedColor: Colors.blue)
  );

  PreferencesService._init();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _loadThemeState();
  }

  void _loadThemeState() {
    final t = _prefs?.getString('theme_mode');
    ThemeMode mode = ThemeMode.system;
    if (t == 'light') mode = ThemeMode.light;
    else if (t == 'dark') mode = ThemeMode.dark;

    final colorValue = _prefs?.getInt('seed_color') ?? Colors.blue.value;
    final seedColor = Color(colorValue);

    final wallpaperPath = _prefs?.getString('wallpaper_path');

    themeNotifier.value = AppThemeState(
      themeMode: mode,
      seedColor: seedColor,
      wallpaperPath: wallpaperPath,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeNotifier.value = themeNotifier.value.copyWith(themeMode: mode);
    String val = 'system';
    if (mode == ThemeMode.light) val = 'light';
    else if (mode == ThemeMode.dark) val = 'dark';
    await _prefs?.setString('theme_mode', val);
  }

  Future<void> setSeedColor(Color color) async {
    themeNotifier.value = themeNotifier.value.copyWith(seedColor: color);
    await _prefs?.setInt('seed_color', color.value);
  }

  Future<void> setWallpaper(String? path) async {
    themeNotifier.value = themeNotifier.value.copyWith(wallpaperPath: path);
    if (path == null) {
      await _prefs?.remove('wallpaper_path');
    } else {
      await _prefs?.setString('wallpaper_path', path);
    }
  }

  bool get isDndEnabled => _prefs?.getBool('dnd_enabled') ?? false;

  Future<void> setDndEnabled(bool value) async {
    await _prefs?.setBool('dnd_enabled', value);
  }

  String? getString(String key) => _prefs?.getString(key);
  Future<void> setString(String key, String value) async {
    await _prefs?.setString(key, value);
  }
}
