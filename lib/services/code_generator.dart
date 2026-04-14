import '../models/app_shell_config.dart';
import '../models/figma_node.dart';
import 'token_mapper.dart';

class GeneratorOptions {
  final String screenName;
  final AppShellConfig shellConfig;
  final TokenMapper tokenMapper;

  const GeneratorOptions({
    required this.screenName,
    required this.shellConfig,
    required this.tokenMapper,
  });
}

/// Generates theme-aware, responsive Flutter widget code from a FigmaNode tree
class CodeGenerator {
  final GeneratorOptions options;
  int _indent = 0;
  final StringBuffer _buffer = StringBuffer();

  CodeGenerator({required this.options});

  String generate(FigmaNode rootNode) {
    _buffer.clear();
    _indent = 0;

    final className = _toClassName(options.screenName);

    _writeLine("import 'package:flutter/material.dart';");
    _writeLine('');
    _writeLine('class ${className}Screen extends StatelessWidget {');
    _indent++;
    _writeLine('const ${className}Screen({super.key});');
    _writeLine('');
    _writeLine('@override');
    _writeLine('Widget build(BuildContext context) {');
    _indent++;

    // Emit responsive variables at the top of build()
    _writeLine('final theme = Theme.of(context);');
    if (options.shellConfig.responsiveStrategy != 'layoutbuilder') {
      _writeLine('final size = MediaQuery.of(context).size;');
      _writeLine('final screenWidth = size.width;');
      _writeLine('final screenHeight = size.height;');
    }
    _writeLine('');

    if (options.shellConfig.responsiveStrategy == 'layoutbuilder') {
      _writeLine('return LayoutBuilder(');
      _indent++;
      _writeLine('builder: (context, constraints) {');
      _indent++;
      _writeLine('final screenWidth = constraints.maxWidth;');
      _writeLine('final screenHeight = constraints.maxHeight;');
      _writeLine('');
      _emitRootContent(rootNode);
      _indent--;
      _writeLine('},');
      _indent--;
      _writeLine(');');
    } else {
      _emitRootContent(rootNode);
    }

    _indent--;
    _writeLine('}');
    _indent--;
    _writeLine('}');

    return _buffer.toString();
  }

  void _emitRootContent(FigmaNode node) {
    // If shell has AppBar/BottomNav, wrap body in Scaffold
    if (options.shellConfig.hasAppBar || options.shellConfig.hasBottomNav) {
      _writeLine('return Scaffold(');
      _indent++;
      _writeLine('body: SafeArea(');
      _indent++;
      _writeLine('child: ');
      _emitNode(node, isRoot: true);
      _writeLine(',');
      _indent--;
      _writeLine('),');
      _indent--;
      _writeLine(');');
    } else {
      _writeLine('return ');
      _emitNode(node, isRoot: true);
      _writeLine(';');
    }
  }

  void _emitNode(FigmaNode node, {bool isRoot = false}) {
    switch (node.type) {
      case 'TEXT':
        _emitText(node);
        break;
      case 'RECTANGLE':
        _emitRectangle(node);
        break;
      case 'VECTOR':
      case 'ELLIPSE':
        _emitPlaceholder(node);
        break;
      case 'FRAME':
      case 'GROUP':
      case 'COMPONENT':
      case 'INSTANCE':
        if (node.isAutoLayout) {
          _emitAutoLayout(node, isRoot: isRoot);
        } else {
          _emitStack(node, isRoot: isRoot);
        }
        break;
      default:
        _emitPlaceholder(node);
    }
  }

  void _emitText(FigmaNode node) {
    final text = node.characters ?? '';
    final safeText = text.replaceAll("'", "\\'").replaceAll('\n', '\\n');

    String styleRef = 'theme.textTheme.bodyMedium';
    if (node.textStyle != null) {
      styleRef = options.tokenMapper.mapFigmaTextStyle(node.textStyle!).replaceAll('Theme.of(context).', 'theme.');
    }

    String colorParam = '';
    if (node.fillColor != null) {
      final colorRef = options.tokenMapper.mapFigmaColor(node.fillColor!).replaceAll('Theme.of(context).', 'theme.');
      colorParam = '.copyWith(color: $colorRef)';
    }

    final alignStr = node.textStyle != null
        ? options.tokenMapper.mapTextAlign(node.textStyle!.textAlign)
        : 'TextAlign.left';

    _writeLine("Text(");
    _indent++;
    _writeLine("'$safeText',");
    _writeLine("style: $styleRef$colorParam,");
    if (alignStr != 'TextAlign.left') _writeLine('textAlign: $alignStr,');
    _indent--;
    _writeLine(')');
  }

  void _emitRectangle(FigmaNode node) {
    final hasColor = node.fillColor != null;
    final colorRef = hasColor
        ? options.tokenMapper.mapFigmaColor(node.fillColor!).replaceAll('Theme.of(context).', 'theme.')
        : 'theme.colorScheme.surfaceContainerHighest';

    _writeLine('Container(');
    _indent++;
    _emitResponsiveSize(node);
    _writeLine('decoration: BoxDecoration(');
    _indent++;
    _writeLine('color: $colorRef,');
    if (node.cornerRadius != null && node.cornerRadius! > 0) {
      _writeLine('borderRadius: BorderRadius.circular(${node.cornerRadius!.toStringAsFixed(0)}),');
    }
    _indent--;
    _writeLine('),');
    _indent--;
    _writeLine(')');
  }

  void _emitAutoLayout(FigmaNode node, {bool isRoot = false}) {
    final isRow = node.layoutMode == 'HORIZONTAL';
    final widgetName = isRow ? 'Row' : 'Column';

    final mainAlign = options.tokenMapper.mapMainAxisAlignment(node.primaryAxisAlignItems);
    final crossAlign = options.tokenMapper.mapCrossAxisAlignment(node.counterAxisAlignItems);

    final hasPadding = [
      node.paddingTop,
      node.paddingBottom,
      node.paddingLeft,
      node.paddingRight
    ].any((p) => p != null && p > 0);

    final hasSpacing = node.itemSpacing != null && node.itemSpacing! > 0;
    final hasBackground = node.fillColor != null || node.backgroundColor != null;

    if (hasBackground || hasPadding) {
      _writeLine('Container(');
      _indent++;
      if (!isRoot) _emitResponsiveSize(node);
      if (hasBackground) {
        final color = node.fillColor ?? node.backgroundColor;
        final colorRef = options.tokenMapper.mapFigmaColor(color!).replaceAll('Theme.of(context).', 'theme.');
        _writeLine('color: $colorRef,');
      }
      if (hasPadding) {
        _writeLine(
            'padding: EdgeInsets.fromLTRB(${node.paddingLeft ?? 0}, ${node.paddingTop ?? 0}, ${node.paddingRight ?? 0}, ${node.paddingBottom ?? 0}),');
      }
      _writeLine('child: $widgetName(');
    } else {
      _writeLine('$widgetName(');
    }

    _indent++;
    _writeLine('mainAxisAlignment: $mainAlign,');
    _writeLine('crossAxisAlignment: $crossAlign,');
    _writeLine('children: [');
    _indent++;

    final children = node.children;
    for (int i = 0; i < children.length; i++) {
      _emitNode(children[i]);
      _writeLine(',');
      if (hasSpacing && i < children.length - 1) {
        if (isRow) {
          _writeLine('SizedBox(width: ${node.itemSpacing!.toStringAsFixed(0)}),');
        } else {
          _writeLine('SizedBox(height: ${node.itemSpacing!.toStringAsFixed(0)}),');
        }
      }
    }

    _indent--;
    _writeLine('],');
    _indent--;
    _writeLine(')');

    if (hasBackground || hasPadding) {
      _writeLine(',');
      _indent--;
      _writeLine(')');
    }
  }

  void _emitStack(FigmaNode node, {bool isRoot = false}) {
    final hasBackground = node.fillColor != null || node.backgroundColor != null;

    if (hasBackground) {
      _writeLine('Container(');
      _indent++;
      if (!isRoot) _emitResponsiveSize(node);
      final color = node.fillColor ?? node.backgroundColor;
      final colorRef = options.tokenMapper.mapFigmaColor(color!).replaceAll('Theme.of(context).', 'theme.');
      _writeLine('color: $colorRef,');
      _writeLine('child: ');
    } else if (!isRoot && node.boundingBox != null) {
      _writeLine('SizedBox(');
      _indent++;
      _emitResponsiveSize(node);
      _writeLine('child: ');
    }

    if (node.children.isEmpty) {
      _writeLine('const SizedBox.shrink()');
    } else if (node.children.length == 1) {
      _emitNode(node.children.first);
    } else {
      _writeLine('Stack(');
      _indent++;
      _writeLine('children: [');
      _indent++;
      for (final child in node.children) {
        _emitNode(child);
        _writeLine(',');
      }
      _indent--;
      _writeLine('],');
      _indent--;
      _writeLine(')');
    }

    if (hasBackground) {
      _indent--;
      _writeLine(',');
      _writeLine(')');
    } else if (!isRoot && node.boundingBox != null) {
      _indent--;
      _writeLine(',');
      _writeLine(')');
    }
  }

  void _emitPlaceholder(FigmaNode node) {
    final name = node.name.replaceAll("'", "\\'");
    _writeLine('// TODO: Implement "$name" (${node.type})');
    _writeLine('const Placeholder()');
  }

  void _emitResponsiveSize(FigmaNode node) {
    if (node.boundingBox == null) return;

    final w = node.boundingBox!.width;
    final h = node.boundingBox!.height;

    switch (options.shellConfig.responsiveStrategy) {
      case 'mediaquery':
        _writeLine('width: screenWidth * ${(w / 390).toStringAsFixed(3)},');
        _writeLine('height: screenHeight * ${(h / 844).toStringAsFixed(3)},');
        break;
      case 'layoutbuilder':
        _writeLine('width: screenWidth * ${(w / 390).toStringAsFixed(3)},');
        _writeLine('height: screenHeight * ${(h / 844).toStringAsFixed(3)},');
        break;
      case 'mixed':
      default:
        // Use proportional for width, fixed for height (common mobile pattern)
        if (w > 300) {
          _writeLine('width: double.infinity,');
        } else {
          _writeLine('width: screenWidth * ${(w / 390).toStringAsFixed(3)},');
        }
        if (h > 100) {
          _writeLine('height: ${h.toStringAsFixed(0)},');
        } else {
          _writeLine('height: ${h.toStringAsFixed(0)},');
        }
        break;
    }
  }

  void _writeLine(String line) {
    final padding = '  ' * _indent;
    _buffer.writeln('$padding$line');
  }

  String _toClassName(String name) {
    return name
        .split(RegExp(r'[\s_\-]+'))
        .map((w) => w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1))
        .join('');
  }
}
