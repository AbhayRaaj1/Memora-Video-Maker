class ExportSize {
  final int width;
  final int height;

  const ExportSize({
    required this.width,
    required this.height,
  });
}

class EditorOutputHelper {
  static double getAspectRatioValue(String ratio) {
    switch (ratio) {
      case '1:1':
        return 1.0;
      case '4:5':
        return 4 / 5;
      case '16:9':
        return 16 / 9;
      case '9:16':
        return 9 / 16;
      default:
        return 9 / 16;
    }
  }

  static ExportSize getExportSize({
    required String ratio,
    required String resolution,
  }) {
    switch ('$ratio-$resolution') {
      case '1:1-480p':
        return const ExportSize(width: 480, height: 480);
      case '1:1-720p':
        return const ExportSize(width: 720, height: 720);
      case '1:1-1080p':
        return const ExportSize(width: 1080, height: 1080);

      case '4:5-480p':
        return const ExportSize(width: 480, height: 600);
      case '4:5-720p':
        return const ExportSize(width: 720, height: 900);
      case '4:5-1080p':
        return const ExportSize(width: 1080, height: 1350);

      case '16:9-480p':
        return const ExportSize(width: 854, height: 480);
      case '16:9-720p':
        return const ExportSize(width: 1280, height: 720);
      case '16:9-1080p':
        return const ExportSize(width: 1920, height: 1080);

      case '9:16-480p':
        return const ExportSize(width: 480, height: 854);
      case '9:16-720p':
        return const ExportSize(width: 720, height: 1280);
      case '9:16-1080p':
        return const ExportSize(width: 1080, height: 1920);

      default:
        return const ExportSize(width: 720, height: 1280);
    }
  }

  static String getResolutionLabel({
    required String ratio,
    required String resolution,
  }) {
    final size = getExportSize(
      ratio: ratio,
      resolution: resolution,
    );
    return '${size.width}x${size.height}';
  }
}