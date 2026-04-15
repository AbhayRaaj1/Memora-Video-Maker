import 'package:share_plus/share_plus.dart';
import 'dart:io';

class ShareService {
  static Future<void> shareApp() async {
    final file = File('/storage/emulated/0/Download/app-release.apk');

    if (await file.exists()) {
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Download Memora Video Maker 🎬',
      );
    } else {
      await Share.share(
        'Download Memora Video Maker:\n(put your link here)',
      );
    }
  }
}