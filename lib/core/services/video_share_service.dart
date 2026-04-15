import 'dart:io';
import 'package:share_plus/share_plus.dart';

class VideoShareService {
  static Future<void> shareVideo(String videoPath) async {
    final file = File(videoPath);

    if (!file.existsSync()) {
      throw Exception('Video file not found');
    }

    await Share.shareXFiles(
      [XFile(videoPath)],
      text: 'Created with Memora Video Maker',
    );
  }
}