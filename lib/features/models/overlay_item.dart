class OverlayItem {
  final String id;
  final String assetPath;
  final double opacity;

  OverlayItem({
    required this.id,
    required this.assetPath,
    required this.opacity,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'assetPath': assetPath,
      'opacity': opacity,
    };
  }

  factory OverlayItem.fromMap(Map<String, dynamic> map) {
    return OverlayItem(
      id: map['id'] ?? '',
      assetPath: map['assetPath'] ?? '',
      opacity: (map['opacity'] ?? 1.0).toDouble(),
    );
  }
}