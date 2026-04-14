class FigmaColor {
  final double r, g, b, a;
  const FigmaColor({required this.r, required this.g, required this.b, this.a = 1.0});

  factory FigmaColor.fromJson(Map<String, dynamic> json) => FigmaColor(
        r: (json['r'] as num).toDouble(),
        g: (json['g'] as num).toDouble(),
        b: (json['b'] as num).toDouble(),
        a: (json['a'] as num? ?? 1.0).toDouble(),
      );

  String toHex() {
    final ri = (r * 255).round();
    final gi = (g * 255).round();
    final bi = (b * 255).round();
    return '#${ri.toRadixString(16).padLeft(2, '0')}${gi.toRadixString(16).padLeft(2, '0')}${bi.toRadixString(16).padLeft(2, '0')}'.toUpperCase();
  }
}

class FigmaBoundingBox {
  final double x, y, width, height;
  const FigmaBoundingBox({required this.x, required this.y, required this.width, required this.height});

  factory FigmaBoundingBox.fromJson(Map<String, dynamic> json) => FigmaBoundingBox(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        width: (json['width'] as num).toDouble(),
        height: (json['height'] as num).toDouble(),
      );
}

class FigmaTextStyle {
  final String fontFamily;
  final double fontSize;
  final String fontWeight;
  final double lineHeight;
  final String textAlign;

  const FigmaTextStyle({
    required this.fontFamily,
    required this.fontSize,
    required this.fontWeight,
    this.lineHeight = 1.0,
    this.textAlign = 'LEFT',
  });

  factory FigmaTextStyle.fromJson(Map<String, dynamic> json) => FigmaTextStyle(
        fontFamily: json['fontFamily'] ?? 'Roboto',
        fontSize: (json['fontSize'] as num? ?? 14).toDouble(),
        fontWeight: json['fontWeight']?.toString() ?? '400',
        lineHeight: (json['lineHeightPx'] as num? ?? 14).toDouble(),
        textAlign: json['textAlignHorizontal'] ?? 'LEFT',
      );

  String get figmaStyleKey => '$fontFamily/$fontSize/$fontWeight';
}

class FigmaNode {
  final String id;
  final String name;
  final String type;
  final FigmaBoundingBox? boundingBox;
  final FigmaColor? backgroundColor;
  final FigmaColor? fillColor;
  final List<FigmaNode> children;
  final String? characters; // for TEXT nodes
  final FigmaTextStyle? textStyle;
  final double? cornerRadius;
  final double? opacity;
  final String? imageRef;
  final Map<String, String>? componentProperties;
  final String? layoutMode; // HORIZONTAL, VERTICAL, NONE
  final double? paddingTop, paddingBottom, paddingLeft, paddingRight;
  final double? itemSpacing;
  final String? primaryAxisAlignItems;
  final String? counterAxisAlignItems;

  const FigmaNode({
    required this.id,
    required this.name,
    required this.type,
    this.boundingBox,
    this.backgroundColor,
    this.fillColor,
    this.children = const [],
    this.characters,
    this.textStyle,
    this.cornerRadius,
    this.opacity,
    this.imageRef,
    this.componentProperties,
    this.layoutMode,
    this.paddingTop,
    this.paddingBottom,
    this.paddingLeft,
    this.paddingRight,
    this.itemSpacing,
    this.primaryAxisAlignItems,
    this.counterAxisAlignItems,
  });

  factory FigmaNode.fromJson(Map<String, dynamic> json) {
    FigmaColor? fillColor;
    final fills = json['fills'] as List?;
    if (fills != null && fills.isNotEmpty) {
      final fill = fills.first as Map<String, dynamic>;
      if (fill['type'] == 'SOLID' && fill['color'] != null) {
        fillColor = FigmaColor.fromJson(fill['color']);
      }
    }

    return FigmaNode(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'FRAME',
      boundingBox: json['absoluteBoundingBox'] != null
          ? FigmaBoundingBox.fromJson(json['absoluteBoundingBox'])
          : null,
      backgroundColor: json['backgroundColor'] != null
          ? FigmaColor.fromJson(json['backgroundColor'])
          : null,
      fillColor: fillColor,
      children: (json['children'] as List? ?? [])
          .map((c) => FigmaNode.fromJson(c as Map<String, dynamic>))
          .toList(),
      characters: json['characters'],
      textStyle: json['style'] != null
          ? FigmaTextStyle.fromJson(json['style'])
          : null,
      cornerRadius: (json['cornerRadius'] as num?)?.toDouble(),
      opacity: (json['opacity'] as num?)?.toDouble(),
      layoutMode: json['layoutMode'],
      paddingTop: (json['paddingTop'] as num?)?.toDouble(),
      paddingBottom: (json['paddingBottom'] as num?)?.toDouble(),
      paddingLeft: (json['paddingLeft'] as num?)?.toDouble(),
      paddingRight: (json['paddingRight'] as num?)?.toDouble(),
      itemSpacing: (json['itemSpacing'] as num?)?.toDouble(),
      primaryAxisAlignItems: json['primaryAxisAlignItems'],
      counterAxisAlignItems: json['counterAxisAlignItems'],
    );
  }

  bool get isFrame => type == 'FRAME';
  bool get isText => type == 'TEXT';
  bool get isRectangle => type == 'RECTANGLE';
  bool get isGroup => type == 'GROUP';
  bool get isComponent => type == 'COMPONENT' || type == 'INSTANCE';
  bool get isImage => type == 'RECTANGLE' && imageRef != null;
  bool get isAutoLayout => layoutMode == 'HORIZONTAL' || layoutMode == 'VERTICAL';
}
