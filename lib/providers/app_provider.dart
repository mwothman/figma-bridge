import 'package:flutter/material.dart';
import '../models/app_shell_config.dart';
import '../models/theme_mapping.dart';
import '../services/code_generator.dart';
import '../services/figma_service.dart';
import '../services/settings_service.dart';
import '../services/token_mapper.dart';

enum GenerationState { idle, loadingFile, loadingNode, generating, done, error }

class AppProvider extends ChangeNotifier {
  final SettingsService _settings;

  AppProvider(this._settings) {
    _loadFromSettings();
  }

  // Settings
  String _figmaToken = '';
  ThemeMappings _themeMappings = ThemeMappings.defaults;
  AppShellConfig _shellConfig = const AppShellConfig();
  ThemeMode _themeMode = ThemeMode.system;

  // Generator state
  GenerationState _state = GenerationState.idle;
  String _figmaUrl = '';
  String _screenName = 'MyScreen';
  FigmaFileInfo? _fileInfo;
  String? _selectedNodeId;
  String _generatedCode = '';
  String _errorMessage = '';
  List<FigmaPage> _pages = [];

  // Getters
  String get figmaToken => _figmaToken;
  ThemeMappings get themeMappings => _themeMappings;
  AppShellConfig get shellConfig => _shellConfig;
  ThemeMode get themeMode => _themeMode;
  GenerationState get state => _state;
  String get figmaUrl => _figmaUrl;
  String get screenName => _screenName;
  FigmaFileInfo? get fileInfo => _fileInfo;
  String? get selectedNodeId => _selectedNodeId;
  String get generatedCode => _generatedCode;
  String get errorMessage => _errorMessage;
  List<FigmaPage> get pages => _pages;
  bool get isConfigured => _figmaToken.isNotEmpty;
  bool get hasCode => _generatedCode.isNotEmpty;

  void _loadFromSettings() {
    _figmaToken = _settings.figmaToken;
    _themeMappings = _settings.themeMappings;
    _shellConfig = _settings.shellConfig;
    _themeMode = _parseThemeMode(_settings.themeMode);
  }

  ThemeMode _parseThemeMode(String mode) {
    switch (mode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  // Settings actions
  Future<void> saveFigmaToken(String token) async {
    _figmaToken = token;
    await _settings.saveFigmaToken(token);
    notifyListeners();
  }

  Future<void> saveThemeMappings(ThemeMappings mappings) async {
    _themeMappings = mappings;
    await _settings.saveThemeMappings(mappings);
    notifyListeners();
  }

  Future<void> saveShellConfig(AppShellConfig config) async {
    _shellConfig = config;
    await _settings.saveShellConfig(config);
    notifyListeners();
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final modeStr = mode == ThemeMode.light
        ? 'light'
        : mode == ThemeMode.dark
            ? 'dark'
            : 'system';
    await _settings.saveThemeMode(modeStr);
    notifyListeners();
  }

  // Generator actions
  void setFigmaUrl(String url) {
    _figmaUrl = url;
    _fileInfo = null;
    _pages = [];
    _selectedNodeId = null;
    _generatedCode = '';
    _errorMessage = '';
    _state = GenerationState.idle;
    notifyListeners();
  }

  void setScreenName(String name) {
    _screenName = name;
    notifyListeners();
  }

  void selectNode(String nodeId) {
    _selectedNodeId = nodeId;
    _generatedCode = '';
    notifyListeners();
  }

  Future<void> loadFile() async {
    if (_figmaToken.isEmpty) {
      _setError('No Figma token configured. Go to Settings first.');
      return;
    }
    if (_figmaUrl.isEmpty) {
      _setError('Please enter a Figma URL.');
      return;
    }

    _setState(GenerationState.loadingFile);

    try {
      final parsed = FigmaService.parseUrl(_figmaUrl);
      final service = FigmaService(token: _figmaToken);
      _fileInfo = await service.fetchFileInfo(parsed.fileKey);
      _pages = _fileInfo!.pages;

      // If URL already has a node-id, pre-select it
      if (parsed.nodeId != null) {
        _selectedNodeId = parsed.nodeId;
      }

      _setState(GenerationState.idle);
    } on FigmaServiceException catch (e) {
      _setError(e.message);
    } catch (e) {
      _setError('Unexpected error: $e');
    }
  }

  Future<void> generateCode() async {
    if (_selectedNodeId == null) {
      _setError('Select a frame first.');
      return;
    }

    _setState(GenerationState.loadingNode);

    try {
      final parsed = FigmaService.parseUrl(_figmaUrl);
      final service = FigmaService(token: _figmaToken);
      final node = await service.fetchNode(parsed.fileKey, _selectedNodeId!);

      _setState(GenerationState.generating);

      final mapper = TokenMapper(mappings: _themeMappings);
      final generator = CodeGenerator(
        options: GeneratorOptions(
          screenName: _screenName.isEmpty ? node.name : _screenName,
          shellConfig: _shellConfig,
          tokenMapper: mapper,
        ),
      );

      _generatedCode = generator.generate(node);
      _setState(GenerationState.done);
    } on FigmaServiceException catch (e) {
      _setError(e.message);
    } catch (e) {
      _setError('Generation failed: $e');
    }
  }

  void clearCode() {
    _generatedCode = '';
    _state = GenerationState.idle;
    notifyListeners();
  }

  void _setState(GenerationState s) {
    _state = s;
    _errorMessage = '';
    notifyListeners();
  }

  void _setError(String msg) {
    _state = GenerationState.error;
    _errorMessage = msg;
    notifyListeners();
  }
}
