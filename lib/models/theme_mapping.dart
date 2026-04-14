class ColorMapping {
  final String hexColor;
  final String themeReference; // e.g. colorScheme.primary

  const ColorMapping({required this.hexColor, required this.themeReference});

  Map<String, dynamic> toJson() => {
        'hexColor': hexColor,
        'themeReference': themeReference,
      };

  factory ColorMapping.fromJson(Map<String, dynamic> json) => ColorMapping(
        hexColor: json['hexColor'],
        themeReference: json['themeReference'],
      );
}

class TextStyleMapping {
  final String figmaStyle; // e.g. "Inter/24/Bold"
  final String themeReference; // e.g. textTheme.headlineMedium

  const TextStyleMapping({
    required this.figmaStyle,
    required this.themeReference,
  });

  Map<String, dynamic> toJson() => {
        'figmaStyle': figmaStyle,
        'themeReference': themeReference,
      };

  factory TextStyleMapping.fromJson(Map<String, dynamic> json) =>
      TextStyleMapping(
        figmaStyle: json['figmaStyle'],
        themeReference: json['themeReference'],
      );
}

class ThemeMappings {
  final List<ColorMapping> colors;
  final List<TextStyleMapping> textStyles;

  const ThemeMappings({
    this.colors = const [],
    this.textStyles = const [],
  });

  ThemeMappings copyWith({
    List<ColorMapping>? colors,
    List<TextStyleMapping>? textStyles,
  }) {
    return ThemeMappings(
      colors: colors ?? this.colors,
      textStyles: textStyles ?? this.textStyles,
    );
  }

  Map<String, dynamic> toJson() => {
        'colors': colors.map((c) => c.toJson()).toList(),
        'textStyles': textStyles.map((t) => t.toJson()).toList(),
      };

  factory ThemeMappings.fromJson(Map<String, dynamic> json) => ThemeMappings(
        colors: (json['colors'] as List? ?? [])
            .map((c) => ColorMapping.fromJson(c))
            .toList(),
        textStyles: (json['textStyles'] as List? ?? [])
            .map((t) => TextStyleMapping.fromJson(t))
            .toList(),
      );

  // Default Material 3 mappings to get users started
  static ThemeMappings get defaults => const ThemeMappings(
        colors: [
          ColorMapping(hexColor: '#6750A4', themeReference: 'colorScheme.primary'),
          ColorMapping(hexColor: '#FFFFFF', themeReference: 'colorScheme.onPrimary'),
          ColorMapping(hexColor: '#625B71', themeReference: 'colorScheme.secondary'),
          ColorMapping(hexColor: '#7D5260', themeReference: 'colorScheme.tertiary'),
          ColorMapping(hexColor: '#F4EFF4', themeReference: 'colorScheme.surface'),
          ColorMapping(hexColor: '#1C1B1F', themeReference: 'colorScheme.onSurface'),
          ColorMapping(hexColor: '#B3261E', themeReference: 'colorScheme.error'),
        ],
        textStyles: [
          TextStyleMapping(figmaStyle: 'Display Large', themeReference: 'textTheme.displayLarge'),
          TextStyleMapping(figmaStyle: 'Display Medium', themeReference: 'textTheme.displayMedium'),
          TextStyleMapping(figmaStyle: 'Display Small', themeReference: 'textTheme.displaySmall'),
          TextStyleMapping(figmaStyle: 'Headline Large', themeReference: 'textTheme.headlineLarge'),
          TextStyleMapping(figmaStyle: 'Headline Medium', themeReference: 'textTheme.headlineMedium'),
          TextStyleMapping(figmaStyle: 'Headline Small', themeReference: 'textTheme.headlineSmall'),
          TextStyleMapping(figmaStyle: 'Title Large', themeReference: 'textTheme.titleLarge'),
          TextStyleMapping(figmaStyle: 'Title Medium', themeReference: 'textTheme.titleMedium'),
          TextStyleMapping(figmaStyle: 'Title Small', themeReference: 'textTheme.titleSmall'),
          TextStyleMapping(figmaStyle: 'Body Large', themeReference: 'textTheme.bodyLarge'),
          TextStyleMapping(figmaStyle: 'Body Medium', themeReference: 'textTheme.bodyMedium'),
          TextStyleMapping(figmaStyle: 'Body Small', themeReference: 'textTheme.bodySmall'),
          TextStyleMapping(figmaStyle: 'Label Large', themeReference: 'textTheme.labelLarge'),
          TextStyleMapping(figmaStyle: 'Label Medium', themeReference: 'textTheme.labelMedium'),
          TextStyleMapping(figmaStyle: 'Label Small', themeReference: 'textTheme.labelSmall'),
        ],
      );
}
