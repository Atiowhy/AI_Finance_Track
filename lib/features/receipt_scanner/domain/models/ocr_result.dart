enum OcrTextLevel { block, line, element }

class OcrBoundingBox {
  const OcrBoundingBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;

  double get height => bottom - top;

  double get centerX => (left + right) / 2;

  double get centerY => (top + bottom) / 2;
}

class OcrTextNode {
  OcrTextNode({
    required this.text,
    required this.level,
    required this.boundingBox,
    this.confidence,
    this.angle,
    List<OcrTextNode> children = const [],
  }) : children = List.unmodifiable(children);

  final String text;

  final OcrTextLevel level;

  final OcrBoundingBox boundingBox;

  final double? confidence;

  final double? angle;

  final List<OcrTextNode> children;
}

class OcrResult {
  OcrResult({
    required this.imagePath,
    required this.text,
    required List<OcrTextNode> blocks,
    required this.processingTimeMs,
  }) : blocks = List.unmodifiable(blocks);

  final String imagePath;

  final String text;

  final List<OcrTextNode> blocks;

  final int processingTimeMs;

  bool get hasText => text.trim().isNotEmpty;

  int get characterCount => text.length;

  int get blockCount => blocks.length;

  List<OcrTextNode> get lines {
    return List.unmodifiable(blocks.expand((block) => block.children));
  }

  List<OcrTextNode> get elements {
    return List.unmodifiable(lines.expand((line) => line.children));
  }

  int get lineCount => lines.length;

  int get elementCount => elements.length;
}
