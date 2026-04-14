class AppConstants {
  AppConstants._();

  static const String appName = 'Figma Bridge';
  static const String figmaApiBase = 'https://api.figma.com/v1';

  // SharedPreferences keys
  static const String keyFigmaToken = 'figma_token';
  static const String keyThemeMappings = 'theme_mappings';
  static const String keyAppShellConfig = 'app_shell_config';
  static const String keyThemeMode = 'theme_mode';

  // Layout
  static const double sidebarWidth = 320.0;
  static const double minPanelWidth = 280.0;
}
