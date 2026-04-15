class StickerItem {
  final String id;
  final String assetPath;
  final double x;
  final double y;
  final double scale;
  final double rotation;

  StickerItem({
    required this.id,
    required this.assetPath,
    required this.x,
    required this.y,
    required this.scale,
    required this.rotation,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'assetPath': assetPath,
      'x': x,
      'y': y,
      'scale': scale,
      'rotation': rotation,
    };
  }

  factory StickerItem.fromMap(Map<String, dynamic> map) {
    return StickerItem(
      id: map['id'] ?? '',
      assetPath: map['assetPath'] ?? '',
      x: (map['x'] ?? 0.0).toDouble(),
      y: (map['y'] ?? 0.0).toDouble(),
      scale: (map['scale'] ?? 1.0).toDouble(),
      rotation: (map['rotation'] ?? 0.0).toDouble(),
    );
  }
}