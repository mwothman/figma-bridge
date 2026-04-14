import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/app_shell_config.dart';
import '../models/theme_mapping.dart';

class SettingsService {
  final SharedPreferences _prefs;

  SettingsService(this._prefs);

  static Future<SettingsService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsService(prefs);
  }

  // Figma Token
  String get figmaToken => _prefs.getString(AppConstants.keyFigmaToken) ?? '';
  Future<void> saveFigmaToken(String token) =>
      _prefs.setString(AppConstants.keyFigmaToken, token);

  // Theme Mode
  String get themeMode => _prefs.getString(AppConstants.keyThemeMode) ?? 'system';
  Future<void> saveThemeMode(String mode) =>
      _prefs.setString(AppConstants.keyThemeMode, mode);

  // App Shell Config
  AppShellConfig get shellConfig {
    final json = _prefs.getString(AppConstants.keyAppShellConfig);
    if (json == null) return const AppShellConfig();
    try {
      return AppShellConfig.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } catch (_) {
      return const AppShellConfig();
    }
  }

  Future<void> saveShellConfig(AppShellConfig config) =>
      _prefs.setString(AppConstants.keyAppShellConfig, jsonEncode(config.toJson()));

  // Theme Mappings
  ThemeMappings get themeMappings {
    final json = _prefs.getString(AppConstants.keyThemeMappings);
    if (json == null) return ThemeMappings.defaults;
    try {
      return ThemeMappings.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } catch (_) {
      return ThemeMappings.defaults;
    }
  }

  Future<void> saveThemeMappings(ThemeMappings mappings) =>
      _prefs.setString(AppConstants.keyThemeMappings, jsonEncode(mappings.toJson()));

  bool get isConfigured => figmaToken.isNotEmpty;
}
