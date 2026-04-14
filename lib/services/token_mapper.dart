import '../models/figma_node.dart';
import '../models/theme_mapping.dart';

/// Maps raw Figma values (hex colors, text styles) to Theme.of(context) references
class TokenMapper {
  final ThemeMappings mappings;

  TokenMapper({required this.mappings});

  /// Map a hex color string to a theme reference, or return a fallback
  String mapColor(String hex) {
    final normalized = hex.toUpperCase().trim();
    for (final mapping in mappings.colors) {
      if (mapping.hexColor.toUpperCase() == normalized) {
        return 'Theme.of(context).${mapping.themeReference}';
      }
    }
    // Fallback: return Color literal but with a TODO comment
    return 'const Color(0xFF${normalized.replaceAll('#', '')}) /* TODO: map to theme */';
  }

  /// Map a FigmaColor to a theme reference
  String mapFigmaColor(FigmaColor color) => mapColor(color.toHex());

  /// Map a Figma text style key to a theme reference
  String mapTextStyle(String figmaStyleKey) {
    for (final mapping in mappings.textStyles) {
      if (mapping.figmaStyle.toLowerCase() == figmaStyleKey.toLowerCase()) {
        return 'Theme.of(context).${mapping.themeReference}';
      }
    }
    return _unmappedTextStyle(figmaStyleKey);
  }

  String _unmappedTextStyle(String figmaStyleKey) =>
      'Theme.of(context).textTheme.bodyMedium /* TODO: map "$figmaStyleKey" to theme */';

  /// Map a FigmaTextStyle to theme reference
  String mapFigmaTextStyle(FigmaTextStyle style) {
    // Try exact figma style key first
    final byKey = mapTextStyle(style.figmaStyleKey);
    if (!byKey.contains('TODO')) return byKey;

    // Fallback: guess by font size
    return _guessByFontSize(style.fontSize);
  }

  String _guessByFontSize(double size) {
    if (size >= 57) return 'Theme.of(context).textTheme.displayLarge';
    if (size >= 45) return 'Theme.of(context).textTheme.displayMedium';
    if (size >= 36) return 'Theme.of(context).textTheme.displaySmall';
    if (size >= 32) return 'Theme.of(context).textTheme.headlineLarge';
    if (size >= 28) return 'Theme.of(context).textTheme.headlineMedium';
    if (size >= 24) return 'Theme.of(context).textTheme.headlineSmall';
    if (size >= 22) return 'Theme.of(context).textTheme.titleLarge';
    if (size >= 16) return 'Theme.of(context).textTheme.titleMedium';
    if (size >= 14) return 'Theme.of(context).textTheme.titleSmall';
    if (size >= 16) return 'Theme.of(context).textTheme.bodyLarge';
    if (size >= 14) return 'Theme.of(context).textTheme.bodyMedium';
    if (size >= 12) return 'Theme.of(context).textTheme.bodySmall';
    if (size >= 14) return 'Theme.of(context).textTheme.labelLarge';
    if (size >= 12) return 'Theme.of(context).textTheme.labelMedium';
    return 'Theme.of(context).textTheme.labelSmall';
  }

  /// Map Figma layout alignment to Flutter CrossAxisAlignment
  String mapCrossAxisAlignment(String? figmaAlign) {
    switch (figmaAlign) {
      case 'MIN':
        return 'CrossAxisAlignment.start';
      case 'MAX':
        return 'CrossAxisAlignment.end';
      case 'CENTER':
        return 'CrossAxisAlignment.center';
      case 'SPACE_BETWEEN':
        return 'CrossAxisAlignment.stretch';
      default:
        return 'CrossAxisAlignment.start';
    }
  }

  /// Map Figma layout alignment to Flutter MainAxisAlignment
  String mapMainAxisAlignment(String? figmaAlign) {
    switch (figmaAlign) {
      case 'MIN':
        return 'MainAxisAlignment.start';
      case 'MAX':
        return 'MainAxisAlignment.end';
      case 'CENTER':
        return 'MainAxisAlignment.center';
      case 'SPACE_BETWEEN':
        return 'MainAxisAlignment.spaceBetween';
      default:
        return 'MainAxisAlignment.start';
    }
  }

  /// Map Figma text align to Flutter TextAlign
  String mapTextAlign(String? figmaAlign) {
    switch (figmaAlign) {
      case 'CENTER':
        return 'TextAlign.center';
      case 'RIGHT':
        return 'TextAlign.right';
      case 'JUSTIFIED':
        return 'TextAlign.justify';
      default:
        return 'TextAlign.left';
    }
  }
}
