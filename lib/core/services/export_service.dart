import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../helpers/editor_output_helper.dart';

class ExportService {
  bool _isExporting = false;

  Future<void> _warmUpFFmpeg() async {
    final session = await FFmpegKit.execute('-version');
    final returnCode = await session.getReturnCode();

    debugPrint('WARMUP RETURN CODE: $returnCode');
    debugPrint('WARMUP SUCCESS: ${ReturnCode.isSuccess(returnCode)}');

    await Future.delayed(const Duration(milliseconds: 400));
  }

  Future<String> _copyAssetToTempFile(
      String assetPath, {
        String prefix = 'asset',
      }) async {
    final byteData = await rootBundle.load(assetPath);
    final tempDir = await getTemporaryDirectory();
    final fileName =
        '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${p.basename(assetPath)}';
    final file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
    return file.path;
  }

  String _normalizeTextColor(String color) {
    switch (color.toLowerCase()) {
      case 'black':
        return 'black';
      case 'red':
        return 'red';
      case 'yellow':
        return 'yellow';
      case 'blue':
        return 'blue';
      case 'white':
      default:
        return 'white';
    }
  }

  String _safe(String path) {
    return path.replaceAll('"', r'\"');
  }

  String _normalizeFitMode(String fitMode) {
    switch (fitMode.toLowerCase()) {
      case 'fit':
      case 'contain':
        return 'contain';
      case 'fill':
      case 'cover':
      default:
        return 'cover';
    }
  }

  Future<void> _ensureFileExists(String path, String label) async {
    final file = File(path);
    if (!await file.exists()) {
      throw Exception('$label not found: $path');
    }
    final size = await file.length();
    if (size == 0) {
      throw Exception('$label is empty: $path');
    }
  }

  Future<void> _waitForFileReady(String path, String label) async {
    final file = File(path);

    for (int retry = 0; retry < 40; retry++) {
      await Future.delayed(const Duration(milliseconds: 250));

      final exists = await file.exists();
      if (!exists) continue;

      final size = await file.length();
      if (size > 0) return;
    }

    throw Exception('$label was not created properly: $path');
  }

  Future<void> _runFfmpegOrThrow(
      String command, {
        required String label,
      }) async {
    debugPrint('$label CMD: $command');

    final session = await FFmpegKit.execute(command);
    final returnCode = await session.getReturnCode();

    if (!ReturnCode.isSuccess(returnCode)) {
      final logs = await session.getAllLogsAsString();
      debugPrint('$label LOGS: $logs');
      throw Exception('$label failed');
    }
  }

  Future<String?> _prepareAssetPath(
      String? assetPath, {
        String prefix = 'asset',
      }) async {
    debugPrint('Preparing asset path: $assetPath');

    if (assetPath == null || assetPath.trim().isEmpty) return null;

    if (assetPath.startsWith('emoji:')) {
      return null;
    }

    try {
      if (assetPath.startsWith('assets/')) {
        debugPrint('Copying asset to temp: $assetPath');
        final tempPath = await _copyAssetToTempFile(assetPath, prefix: prefix);
        await _ensureFileExists(tempPath, '$prefix temp file');
        debugPrint('Prepared temp path: $tempPath');
        return tempPath;
      }

      final file = File(assetPath);
      if (await file.exists() && await file.length() > 0) {
        debugPrint('Using direct file path: $assetPath');
        return assetPath;
      }

      debugPrint('Asset/file path not found or empty: $assetPath');
      return null;
    } catch (e) {
      debugPrint('$prefix preparation failed: $e');
      return null;
    }
  }

  String _getPresetFilterEq(String preset) {
    switch (preset.toLowerCase()) {
      case 'warm':
        return ',eq=saturation=1.08:contrast=1.04,colorbalance=rs=.05:gs=.02:bs=-.03';
      case 'cool':
        return ',eq=saturation=1.04:contrast=1.02,colorbalance=rs=-.03:gs=.00:bs=.05';
      case 'vintage':
        return ',eq=saturation=0.85:contrast=1.05,colorbalance=rs=.06:gs=.01:bs=-.05';
      case 'normal':
      case 'custom':
      default:
        return '';
    }
  }

  String _getSafeResolution({
    required String requestedResolution,
    required int photoCount,
    required bool hasSticker,
    required bool hasHeavyFilters,
    required bool hasText,
  }) {
    var safeResolution = requestedResolution;
    final hasHeavyEffects = hasSticker || hasHeavyFilters || hasText;

    if (photoCount > 25) {
      safeResolution = '480p';
    } else if (photoCount > 15 && safeResolution == '1080p') {
      safeResolution = '720p';
    } else if (safeResolution == '1080p' && hasHeavyEffects && photoCount > 8) {
      safeResolution = '720p';
    }

    if (safeResolution == '1080p' &&
        hasSticker &&
        hasHeavyFilters &&
        hasText &&
        photoCount > 5) {
      safeResolution = '720p';
    }

    return safeResolution;
  }

  String _escapeDrawText(String text) {
    return text
        .replaceAll(r'\', r'\\')
        .replaceAll(':', r'\:')
        .replaceAll("'", r"\'")
        .replaceAll('%', r'\%')
        .replaceAll(',', r'\,')
        .replaceAll('[', r'\[')
        .replaceAll(']', r'\]')
        .replaceAll(';', r'\;');
  }

  int _clampInt(num value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value.round();
  }

  String _getTextYExpression({
    required String textPosition,
    required double textOffsetY,
  }) {
    late final String baseY;

    switch (textPosition.toLowerCase()) {
      case 'top':
        baseY = '80';
        break;
      case 'center':
        baseY = '(h-text_h)/2';
        break;
      case 'bottom':
      default:
        baseY = 'h-text_h-80';
        break;
    }

    final offset = textOffsetY.round();
    if (offset == 0) return baseY;
    if (offset > 0) return '($baseY+$offset)';
    return '($baseY$offset)';
  }

  String _getTextXExpression(double textOffsetX) {
    final offset = textOffsetX.round();
    const baseX = '(w-text_w)/2';

    if (offset == 0) return baseX;
    if (offset > 0) return '($baseX+$offset)';
    return '($baseX$offset)';
  }

  String _getStickerOverlayExpression({
    required String stickerPosition,
    required double stickerOffsetX,
    required double stickerOffsetY,
  }) {
    late final String baseX;
    late final String baseY;

    switch (stickerPosition.toLowerCase()) {
      case 'top':
        baseX = '(main_w-overlay_w)/2';
        baseY = '40';
        break;
      case 'bottom':
        baseX = '(main_w-overlay_w)/2';
        baseY = 'main_h-overlay_h-40';
        break;
      case 'center':
      default:
        baseX = '(main_w-overlay_w)/2';
        baseY = '(main_h-overlay_h)/2';
        break;
    }

    final x = stickerOffsetX.round();
    final y = stickerOffsetY.round();

    final xExpr = x == 0 ? baseX : (x > 0 ? '($baseX+$x)' : '($baseX$x)');
    final yExpr = y == 0 ? baseY : (y > 0 ? '($baseY+$y)' : '($baseY$y)');

    return '$xExpr:$yExpr';
  }

  String _mapTransitionType(String value) {
    switch (value.toLowerCase()) {
      case 'fade':
        return 'fade';
      case 'slide':
      case 'slideleft':
        return 'slideleft';
      case 'slideright':
        return 'slideright';
      case 'zoom':
        return 'circleopen';
      case 'dissolve':
        return 'dissolve';
      case 'flip':
        return 'hblur';
      case 'motion':
        return 'smoothleft';
      case 'wipeleft':
        return 'wipeleft';
      case 'wiperight':
        return 'wiperight';
      default:
        return 'fade';
    }
  }

  List<double> _getEffectiveDurations(
      List<double> imageDurations,
      double speed,
      ) {
    final safeSpeed = speed <= 0 ? 1.0 : speed;
    return imageDurations
        .map((d) => (d / safeSpeed).clamp(0.8, 30.0))
        .toList();
  }

  double _getEffectiveTransitionDuration(
      double transitionDuration,
      double speed,
      ) {
    final safeSpeed = speed <= 0 ? 1.0 : speed;
    return (transitionDuration / safeSpeed).clamp(0.2, 1.5);
  }

  String _buildBasePhotoChain({
    required int width,
    required int height,
    required String fitMode,
    required String baseImageFilter,
    required String drawTextFilter,
    required bool useBackgroundPattern,
    required int patternInputIndex,
  }) {
    final normalizedFitMode = _normalizeFitMode(fitMode);

    if (useBackgroundPattern) {
      return '[${patternInputIndex}:v]scale=$width:$height[pattern];'
          '[0:v]scale=$width:$height:force_original_aspect_ratio=decrease,'
          'pad=$width:$height:(ow-iw)/2:(oh-ih)/2,$baseImageFilter$drawTextFilter[main];'
          '[pattern][main]overlay=0:0[tmp0]';
    }

    if (normalizedFitMode == 'contain') {
      return '[0:v]scale=$width:$height:force_original_aspect_ratio=decrease,'
          'pad=$width:$height:(ow-iw)/2:(oh-ih)/2,$baseImageFilter$drawTextFilter[tmp0]';
    }

    return '[0:v]scale=$width:$height:force_original_aspect_ratio=increase,'
        'crop=$width:$height,$baseImageFilter$drawTextFilter[tmp0]';
  }

  String? _readDynamicString(dynamic source, List<String> keys) {
    for (final key in keys) {
      try {
        final value = (source as dynamic).toMap()[key];
        if (value is String && value.trim().isNotEmpty) return value;
      } catch (_) {}

      try {
        final dynamic value = switch (key) {
          'path' => (source as dynamic).path,
          'imagePath' => (source as dynamic).imagePath,
          'assetPath' => (source as dynamic).assetPath,
          'overlayPath' => (source as dynamic).overlayPath,
          _ => null,
        };
        if (value is String && value.trim().isNotEmpty) return value;
      } catch (_) {}
    }
    return null;
  }

  double? _readDynamicDouble(dynamic source, List<String> keys) {
    for (final key in keys) {
      try {
        final value = (source as dynamic).toMap()[key];
        if (value is num) return value.toDouble();
      } catch (_) {}

      try {
        final dynamic value = switch (key) {
          'opacity' => (source as dynamic).opacity,
          _ => null,
        };
        if (value is num) return value.toDouble();
      } catch (_) {}
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> _normalizeOverlayEntries(
      List<dynamic>? overlays,
      ) async {
    if (overlays == null || overlays.isEmpty) return [];

    final List<Map<String, dynamic>> result = [];

    for (int i = 0; i < overlays.length; i++) {
      final item = overlays[i];

      final rawPath = _readDynamicString(
        item,
        ['path', 'imagePath', 'assetPath', 'overlayPath'],
      );

      if (rawPath == null || rawPath.trim().isEmpty) continue;

      final normalizedPath =
      await _prepareAssetPath(rawPath, prefix: 'overlay_$i');
      if (normalizedPath == null || normalizedPath.trim().isEmpty) continue;

      final opacity =
      (_readDynamicDouble(item, ['opacity']) ?? 1.0).clamp(0.0, 1.0);

      result.add({
        'path': normalizedPath,
        'opacity': opacity,
      });
    }

    return result;
  }

  Future<void> _createClips({
    required List<String> photoPaths,
    required List<double> effectiveDurations,
    required Directory clipsDir,
    required int width,
    required int height,
    required String baseImageFilter,
    required String drawTextFilter,
    required List<String?> stickerPathsPerImage,
    required List<double> stickerScalesPerImage,
    required List<String> stickerPositionsPerImage,
    required List<double> stickerOffsetXsPerImage,
    required List<double> stickerOffsetYsPerImage,
    required List<String> clipPaths,
    required String safeResolution,
    required String fitMode,
    required String? normalizedFramePath,
    required String? normalizedLightLeakPath,
    required String? normalizedThemeOverlayPath,
    required String? normalizedBackgroundPatternPath,
    required List<Map<String, dynamic>> normalizedOverlays,
  }) async {
    for (int i = 0; i < photoPaths.length; i++) {
      debugPrint('--- CLIP INDEX: $i ---');
      debugPrint('frame in clip: $normalizedFramePath');
      debugPrint('light leak in clip: $normalizedLightLeakPath');
      debugPrint('theme overlay in clip: $normalizedThemeOverlayPath');
      debugPrint('background pattern in clip: $normalizedBackgroundPatternPath');
      debugPrint('normalized overlays count in clip: ${normalizedOverlays.length}');

      final imagePath = photoPaths[i];
      final rawDuration =
      i < effectiveDurations.length ? effectiveDurations[i] : 3.0;
      final duration = rawDuration.clamp(0.8, 30.0);

      final clipPath = p.join(clipsDir.path, 'clip_$i.mp4');
      clipPaths.add(clipPath);

      final stickerPathForThisImage =
      i < stickerPathsPerImage.length ? stickerPathsPerImage[i] : null;
      final hasStickerForThisImage =
          stickerPathForThisImage != null &&
              stickerPathForThisImage.trim().isNotEmpty;

      final stickerPosition = i < stickerPositionsPerImage.length
          ? stickerPositionsPerImage[i]
          : 'center';
      final stickerOffsetX =
      i < stickerOffsetXsPerImage.length ? stickerOffsetXsPerImage[i] : 0.0;
      final stickerOffsetY =
      i < stickerOffsetYsPerImage.length ? stickerOffsetYsPerImage[i] : 0.0;
      final stickerScale =
      i < stickerScalesPerImage.length ? stickerScalesPerImage[i] : 1.0;

      final stickerOverlayPosition = _getStickerOverlayExpression(
        stickerPosition: stickerPosition,
        stickerOffsetX: stickerOffsetX,
        stickerOffsetY: stickerOffsetY,
      );

      final baseStickerWidth = safeResolution == '1080p' ? 70 : 90;
      final scaledStickerWidth =
      (baseStickerWidth * stickerScale).clamp(40, 220).toInt();

      int inputIndex = 1;
      final List<String> inputArgs = [];
      final List<String> chains = [];

      String currentLabel;

      if (normalizedBackgroundPatternPath != null) {
        inputArgs.add('-loop 1 -i "${_safe(normalizedBackgroundPatternPath)}"');
      }

      chains.add(
        _buildBasePhotoChain(
          width: width,
          height: height,
          fitMode: fitMode,
          baseImageFilter: baseImageFilter,
          drawTextFilter: drawTextFilter,
          useBackgroundPattern: normalizedBackgroundPatternPath != null,
          patternInputIndex: inputIndex,
        ),
      );

      currentLabel = 'tmp0';

      if (normalizedBackgroundPatternPath != null) {
        inputIndex++;
      }

      if (hasStickerForThisImage) {
        inputArgs.add('-loop 1 -i "${_safe(stickerPathForThisImage!)}"');
        final nextLabel = 'tmp$inputIndex';
        chains.add(
          '[${inputIndex}:v]scale=$scaledStickerWidth:-1[st];'
              '[$currentLabel][st]overlay=$stickerOverlayPosition:enable=\'between(t,0,$duration)\'[$nextLabel]',
        );
        currentLabel = nextLabel;
        inputIndex++;
      }

      for (int ovIndex = 0; ovIndex < normalizedOverlays.length; ovIndex++) {
        final overlayEntry = normalizedOverlays[ovIndex];
        final overlayPath = overlayEntry['path'] as String?;
        final overlayOpacity =
            (overlayEntry['opacity'] as num?)?.toDouble() ?? 1.0;

        if (overlayPath == null || overlayPath.trim().isEmpty) continue;

        inputArgs.add('-loop 1 -i "${_safe(overlayPath)}"');

        final overlayStreamLabel = 'ov$inputIndex';
        final fadedOverlayLabel = 'ovf$inputIndex';
        final nextLabel = 'tmp$inputIndex';

        if (overlayOpacity < 0.999) {
          chains.add(
            '[${inputIndex}:v]scale=$width:$height,format=rgba,colorchannelmixer=aa=${overlayOpacity.toStringAsFixed(3)}[$fadedOverlayLabel];'
                '[$currentLabel][$fadedOverlayLabel]overlay=0:0:eof_action=pass[$nextLabel]',
          );
        } else {
          chains.add(
            '[${inputIndex}:v]scale=$width:$height[$overlayStreamLabel];'
                '[$currentLabel][$overlayStreamLabel]overlay=0:0:eof_action=pass[$nextLabel]',
          );
        }

        currentLabel = nextLabel;
        inputIndex++;
      }

      if (normalizedLightLeakPath != null) {
        inputArgs.add('-loop 1 -i "${_safe(normalizedLightLeakPath)}"');
        final nextLabel = 'tmp$inputIndex';
        chains.add(
          '[${inputIndex}:v]scale=$width:$height[ll];'
              '[$currentLabel][ll]overlay=0:0:eof_action=pass[$nextLabel]',
        );
        currentLabel = nextLabel;
        inputIndex++;
      }

      if (normalizedThemeOverlayPath != null) {
        inputArgs.add('-loop 1 -i "${_safe(normalizedThemeOverlayPath)}"');
        final nextLabel = 'tmp$inputIndex';
        chains.add(
          '[${inputIndex}:v]scale=$width:$height[to];'
              '[$currentLabel][to]overlay=0:0:eof_action=pass[$nextLabel]',
        );
        currentLabel = nextLabel;
        inputIndex++;
      }

      if (normalizedFramePath != null) {
        inputArgs.add('-loop 1 -i "${_safe(normalizedFramePath)}"');
        chains.add(
          '[${inputIndex}:v]scale=$width:$height[fr];'
              '[$currentLabel][fr]overlay=0:0:eof_action=pass,format=yuv420p[v]',
        );
      } else {
        chains.add('[$currentLabel]format=yuv420p[v]');
      }

      final cmd =
          '-y -loop 1 -i "${_safe(imagePath)}" ${inputArgs.join(' ')} '
          '-t $duration '
          '-filter_complex "${chains.join(';')}" '
          '-map "[v]" '
          '-r 30 '
          '-preset ultrafast '
          '-c:v libx264 '
          '-pix_fmt yuv420p '
          '-movflags +faststart '
          '"${_safe(clipPath)}"';

      await _runFfmpegOrThrow(
        cmd,
        label: 'CREATE CLIP [$i]',
      );

      await _waitForFileReady(clipPath, 'Clip file');
    }
  }

  Future<String> _mergeClipsWithTransitions({
    required Directory clipsDir,
    required List<String> clipPaths,
    required List<double> effectiveDurations,
    required String transitionType,
    required double effectiveTransitionDuration,
  }) async {
    if (clipPaths.isEmpty) {
      throw Exception('No clips created');
    }

    if (clipPaths.length == 1) {
      return clipPaths.first;
    }

    final mergedVideoPath = p.join(
      clipsDir.path,
      'merged_${DateTime.now().millisecondsSinceEpoch}.mp4',
    );

    final List<String> inputArgs = [];
    for (final path in clipPaths) {
      inputArgs.add('-i "${_safe(path)}"');
    }

    final mappedTransition = _mapTransitionType(transitionType);
    final safeTransitionDuration = effectiveTransitionDuration.clamp(0.2, 1.2);

    final List<String> chainParts = [];
    double cumulativeOffset =
        (effectiveDurations.isNotEmpty ? effectiveDurations[0] : 3.0) -
            safeTransitionDuration;

    String currentLabel = '[0:v]';

    for (int i = 1; i < clipPaths.length; i++) {
      final outputLabel = i == clipPaths.length - 1 ? '[v]' : '[x$i]';

      chainParts.add(
        '$currentLabel[$i:v]xfade=transition=$mappedTransition:duration=$safeTransitionDuration:offset=${cumulativeOffset.toStringAsFixed(2)}$outputLabel',
      );

      currentLabel = outputLabel;

      cumulativeOffset +=
          (i < effectiveDurations.length ? effectiveDurations[i] : 3.0) -
              safeTransitionDuration;
    }

    final mergeCmd =
        '-y ${inputArgs.join(' ')} '
        '-filter_complex "${chainParts.join(';')}" '
        '-map "[v]" '
        '-r 30 '
        '-c:v libx264 '
        '-preset ultrafast '
        '-pix_fmt yuv420p '
        '-movflags +faststart '
        '"${_safe(mergedVideoPath)}"';

    await _runFfmpegOrThrow(
      mergeCmd,
      label: 'MERGE CLIPS WITH TRANSITIONS',
    );

    await _waitForFileReady(mergedVideoPath, 'Merged video');
    return mergedVideoPath;
  }

  String _buildAtempoChain(double speed) {
    final safeSpeed = speed.clamp(0.5, 2.0);
    return 'atempo=${safeSpeed.toStringAsFixed(2)},aresample=async=1';
  }

  Future<String> _attachMusicOrCopy({
    required String mergedVideoPath,
    required String finalOutputPath,
    required String? musicPath,
    required double? audioTrimStart,
    required double? audioTrimEnd,
    required double speed,
  }) async {
    if (musicPath == null || musicPath.trim().isEmpty) {
      await File(mergedVideoPath).copy(finalOutputPath);
      await _waitForFileReady(finalOutputPath, 'Final exported video');
      return finalOutputPath;
    }

    final musicFile = File(musicPath);
    if (!await musicFile.exists()) {
      throw Exception('Selected audio file not found');
    }

    final start = (audioTrimStart ?? 0.0).clamp(0.0, 999999.0);
    final end = (audioTrimEnd ?? 0.0).clamp(0.0, 999999.0);
    final shouldTrim = end > start;
    final atempoChain = _buildAtempoChain(speed);

    final musicCmd = shouldTrim
        ? '-y -i "${_safe(mergedVideoPath)}" '
        '-ss $start -to $end -i "${_safe(musicPath)}" '
        '-map 0:v:0 -map 1:a:0 '
        '-c:v copy -c:a aac -b:a 192k -ar 44100 -ac 2 '
        '-af "$atempoChain" -shortest -movflags +faststart '
        '"${_safe(finalOutputPath)}"'
        : '-y -i "${_safe(mergedVideoPath)}" -i "${_safe(musicPath)}" '
        '-map 0:v:0 -map 1:a:0 '
        '-c:v copy -c:a aac -b:a 192k -ar 44100 -ac 2 '
        '-af "$atempoChain" -shortest -movflags +faststart '
        '"${_safe(finalOutputPath)}"';

    await _runFfmpegOrThrow(
      musicCmd,
      label: 'MERGE MUSIC',
    );

    await _waitForFileReady(finalOutputPath, 'Final exported video');
    return finalOutputPath;
  }

  Future<String> _exportAttempt({
    required List<String> photoPaths,
    required List<double> imageDurations,
    required String aspectRatio,
    required String resolution,
    required String transitionType,
    required double transitionDuration,
    required double speed,
    String? musicPath,
    double? audioTrimStart,
    double? audioTrimEnd,
    String overlayText = '',
    String textPosition = 'bottom',
    double textSize = 32.0,
    String textColor = 'white',
    double textOffsetX = 0.0,
    double textOffsetY = 0.0,
    double textScale = 1.0,
    double brightness = 0.0,
    double contrast = 1.0,
    double saturation = 1.0,
    double blur = 0.0,
    String presetFilter = 'normal',
    String fitMode = 'cover',
    String? stickerPath,
    double stickerScale = 1.0,
    String stickerPosition = 'center',
    double stickerOffsetX = 0.0,
    double stickerOffsetY = 0.0,
    List<String?>? stickerPathsPerImage,
    List<double>? stickerScalesPerImage,
    List<String>? stickerPositionsPerImage,
    List<double>? stickerOffsetXsPerImage,
    List<double>? stickerOffsetYsPerImage,
    String? selectedFrame,
    String? selectedLightLeak,
    String? selectedThemeOverlay,
    String? selectedBackgroundPattern,
    List<dynamic>? overlays,
  }) async {
    Directory? clipsDir;

    String? normalizedFramePath;
    String? normalizedLightLeakPath;
    String? normalizedThemeOverlayPath;
    String? normalizedBackgroundPatternPath;

    final List<String?> normalizedStickerPathsPerImage = [];
    List<Map<String, dynamic>> normalizedOverlays = [];

    try {
      if (photoPaths.isEmpty) {
        throw Exception('No photos selected');
      }

      for (final path in photoPaths) {
        final file = File(path);
        if (!await file.exists()) {
          throw Exception('Image not found: $path');
        }
      }

      final tempDir = await getTemporaryDirectory();
      final appDocDir = await getApplicationDocumentsDirectory();

      final exportDir = Directory(p.join(appDocDir.path, 'exports'));
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      clipsDir = Directory(
        p.join(
          tempDir.path,
          'export_clips_${DateTime.now().millisecondsSinceEpoch}',
        ),
      );
      if (!await clipsDir.exists()) {
        await clipsDir.create(recursive: true);
      }

      normalizedFramePath =
      await _prepareAssetPath(selectedFrame, prefix: 'frame');
      normalizedLightLeakPath =
      await _prepareAssetPath(selectedLightLeak, prefix: 'light');
      normalizedThemeOverlayPath =
      await _prepareAssetPath(selectedThemeOverlay, prefix: 'theme');
      normalizedBackgroundPatternPath =
      await _prepareAssetPath(selectedBackgroundPattern, prefix: 'pattern');

      normalizedOverlays = await _normalizeOverlayEntries(overlays);

      debugPrint('RAW selectedFrame: $selectedFrame');
      debugPrint('RAW selectedLightLeak: $selectedLightLeak');
      debugPrint('RAW selectedThemeOverlay: $selectedThemeOverlay');
      debugPrint('RAW selectedBackgroundPattern: $selectedBackgroundPattern');
      debugPrint('RAW overlays count: ${overlays?.length ?? 0}');

      debugPrint('NORMALIZED frame: $normalizedFramePath');
      debugPrint('NORMALIZED lightLeak: $normalizedLightLeakPath');
      debugPrint('NORMALIZED themeOverlay: $normalizedThemeOverlayPath');
      debugPrint('NORMALIZED backgroundPattern: $normalizedBackgroundPatternPath');
      debugPrint('NORMALIZED overlays count: ${normalizedOverlays.length}');

      final effectiveStickerPaths =
          stickerPathsPerImage ??
              List<String?>.filled(photoPaths.length, stickerPath);

      for (int i = 0; i < photoPaths.length; i++) {
        final rawSticker =
        i < effectiveStickerPaths.length ? effectiveStickerPaths[i] : null;
        final normalized = await _prepareAssetPath(
          rawSticker,
          prefix: 'sticker_$i',
        );
        normalizedStickerPathsPerImage.add(normalized);
      }

      final hasSticker = normalizedStickerPathsPerImage.any(
            (path) => path != null && path.trim().isNotEmpty,
      );

      final hasText = overlayText.trim().isNotEmpty;
      final hasHeavyFilters = brightness != 0.0 ||
          contrast != 1.0 ||
          saturation != 1.0 ||
          blur > 0.0 ||
          presetFilter.toLowerCase() != 'normal';

      final safeResolution = _getSafeResolution(
        requestedResolution: resolution,
        photoCount: photoPaths.length,
        hasSticker: hasSticker,
        hasHeavyFilters: hasHeavyFilters,
        hasText: hasText,
      );

      debugPrint('Requested resolution: $resolution');
      debugPrint('Using safe resolution: $safeResolution');

      final exportSize = EditorOutputHelper.getExportSize(
        ratio: aspectRatio,
        resolution: safeResolution,
      );

      final width = exportSize.width;
      final height = exportSize.height;

      final normalizedTextColor = _normalizeTextColor(textColor);
      final safeOverlayText = _escapeDrawText(overlayText);

      final finalTextSize = (textSize * textScale).clamp(18.0, 96.0);
      final safeTextX = _clampInt(textOffsetX, -width ~/ 2, width ~/ 2);
      final safeTextY = _clampInt(textOffsetY, -height ~/ 2, height ~/ 2);

      final textXExpression = _getTextXExpression(safeTextX.toDouble());
      final textYExpression = _getTextYExpression(
        textPosition: textPosition,
        textOffsetY: safeTextY.toDouble(),
      );

      final drawTextFilter = overlayText.trim().isNotEmpty
          ? ",drawtext=fontfile=/system/fonts/Roboto-Regular.ttf:text='$safeOverlayText':x=$textXExpression:y=$textYExpression:fontsize=${finalTextSize.toInt()}:fontcolor=$normalizedTextColor"
          : '';

      final safeBrightness = brightness.clamp(-0.5, 0.5);
      final safeContrast = contrast.clamp(0.8, 1.5);
      final safeSaturation = saturation.clamp(0.0, 1.5);
      final safeBlur = blur.clamp(0.0, 6.0);

      final presetEq = _getPresetFilterEq(presetFilter);
      final blurEq = safeBlur > 0 ? ',boxblur=$safeBlur:1' : '';

      final baseImageFilter =
          'eq=brightness=$safeBrightness:contrast=$safeContrast:saturation=$safeSaturation$presetEq$blurEq';

      final effectiveDurations = _getEffectiveDurations(imageDurations, speed);
      final effectiveTransitionDuration =
      _getEffectiveTransitionDuration(transitionDuration, speed);

      final List<String> clipPaths = [];

      final safeStickerScales = List<double>.generate(photoPaths.length, (i) {
        final raw =
        stickerScalesPerImage != null && i < stickerScalesPerImage.length
            ? stickerScalesPerImage[i]
            : stickerScale;
        return raw.clamp(0.5, 3.0);
      });

      final safeStickerPositions = List<String>.generate(photoPaths.length, (i) {
        if (stickerPositionsPerImage != null &&
            i < stickerPositionsPerImage.length) {
          return stickerPositionsPerImage[i];
        }
        return stickerPosition;
      });

      final safeStickerOffsetXs = List<double>.generate(photoPaths.length, (i) {
        final raw =
        stickerOffsetXsPerImage != null && i < stickerOffsetXsPerImage.length
            ? stickerOffsetXsPerImage[i]
            : stickerOffsetX;
        return _clampInt(raw, -width ~/ 2, width ~/ 2).toDouble();
      });

      final safeStickerOffsetYs = List<double>.generate(photoPaths.length, (i) {
        final raw =
        stickerOffsetYsPerImage != null && i < stickerOffsetYsPerImage.length
            ? stickerOffsetYsPerImage[i]
            : stickerOffsetY;
        return _clampInt(raw, -height ~/ 2, height ~/ 2).toDouble();
      });

      await _createClips(
        photoPaths: photoPaths,
        effectiveDurations: effectiveDurations,
        clipsDir: clipsDir,
        width: width,
        height: height,
        baseImageFilter: baseImageFilter,
        drawTextFilter: drawTextFilter,
        stickerPathsPerImage: normalizedStickerPathsPerImage,
        stickerScalesPerImage: safeStickerScales,
        stickerPositionsPerImage: safeStickerPositions,
        stickerOffsetXsPerImage: safeStickerOffsetXs,
        stickerOffsetYsPerImage: safeStickerOffsetYs,
        clipPaths: clipPaths,
        safeResolution: safeResolution,
        fitMode: _normalizeFitMode(fitMode),
        normalizedFramePath: normalizedFramePath,
        normalizedLightLeakPath: normalizedLightLeakPath,
        normalizedThemeOverlayPath: normalizedThemeOverlayPath,
        normalizedBackgroundPatternPath: normalizedBackgroundPatternPath,
        normalizedOverlays: normalizedOverlays,
      );

      final mergedVideoPath = await _mergeClipsWithTransitions(
        clipsDir: clipsDir,
        clipPaths: clipPaths,
        effectiveDurations: effectiveDurations,
        transitionType: transitionType,
        effectiveTransitionDuration: effectiveTransitionDuration,
      );

      final finalOutputPath = p.join(
        exportDir.path,
        'slideshow_${DateTime.now().millisecondsSinceEpoch}.mp4',
      );

      return await _attachMusicOrCopy(
        mergedVideoPath: mergedVideoPath,
        finalOutputPath: finalOutputPath,
        musicPath: musicPath,
        audioTrimStart: audioTrimStart,
        audioTrimEnd: audioTrimEnd,
        speed: speed,
      );
    } finally {
      try {
        if (clipsDir != null && await clipsDir.exists()) {
          await clipsDir.delete(recursive: true);
        }
      } catch (e) {
        debugPrint('Cleanup clipsDir failed: $e');
      }

      final tempPaths = <String>[
        ...normalizedStickerPathsPerImage.whereType<String>(),
        ...normalizedOverlays
            .map((e) => e['path'] as String?)
            .whereType<String>(),
        if (normalizedFramePath != null) normalizedFramePath,
        if (normalizedLightLeakPath != null) normalizedLightLeakPath,
        if (normalizedThemeOverlayPath != null) normalizedThemeOverlayPath,
        if (normalizedBackgroundPatternPath != null)
          normalizedBackgroundPatternPath,
      ];

      for (final path in tempPaths) {
        try {
          if (path.contains('/cache/') ||
              path.contains('/tmp/') ||
              path.contains('/temporary/')) {
            final file = File(path);
            if (await file.exists()) {
              await file.delete();
            }
          }
        } catch (e) {
          debugPrint('Cleanup temp asset failed: $e');
        }
      }
    }
  }

  Future<String> exportSlideshowVideo({
    required List<String> photoPaths,
    required List<double> imageDurations,
    required String aspectRatio,
    required String resolution,
    required double speed,
    String transitionType = 'fade',
    double transitionDuration = 1.0,
    String? musicPath,
    double? audioTrimStart,
    double? audioTrimEnd,
    String overlayText = '',
    String textPosition = 'bottom',
    double textSize = 32.0,
    String textColor = 'white',
    double textOffsetX = 0.0,
    double textOffsetY = 0.0,
    double textScale = 1.0,
    double brightness = 0.0,
    double contrast = 1.0,
    double saturation = 1.0,
    double blur = 0.0,
    String presetFilter = 'normal',
    String fitMode = 'cover',
    String? stickerPath,
    double stickerScale = 1.0,
    String stickerPosition = 'center',
    double stickerOffsetX = 0.0,
    double stickerOffsetY = 0.0,
    List<String?>? stickerPathsPerImage,
    List<double>? stickerScalesPerImage,
    List<String>? stickerPositionsPerImage,
    List<double>? stickerOffsetXsPerImage,
    List<double>? stickerOffsetYsPerImage,
    String? selectedFrame,
    String? selectedLightLeak,
    String? selectedThemeOverlay,
    String? selectedBackgroundPattern,
    List<dynamic>? overlays,
  }) async {
    if (_isExporting) {
      throw Exception('Export already running');
    }

    _isExporting = true;

    try {
      await _warmUpFFmpeg();

      try {
        return await _exportAttempt(
          photoPaths: photoPaths,
          imageDurations: imageDurations,
          aspectRatio: aspectRatio,
          resolution: resolution,
          transitionType: transitionType,
          transitionDuration: transitionDuration,
          speed: speed,
          musicPath: musicPath,
          audioTrimStart: audioTrimStart,
          audioTrimEnd: audioTrimEnd,
          overlayText: overlayText,
          textPosition: textPosition,
          textSize: textSize,
          textColor: textColor,
          textOffsetX: textOffsetX,
          textOffsetY: textOffsetY,
          textScale: textScale,
          brightness: brightness,
          contrast: contrast,
          saturation: saturation,
          blur: blur,
          presetFilter: presetFilter,
          fitMode: fitMode,
          stickerPath: stickerPath,
          stickerScale: stickerScale,
          stickerPosition: stickerPosition,
          stickerOffsetX: stickerOffsetX,
          stickerOffsetY: stickerOffsetY,
          stickerPathsPerImage: stickerPathsPerImage,
          stickerScalesPerImage: stickerScalesPerImage,
          stickerPositionsPerImage: stickerPositionsPerImage,
          stickerOffsetXsPerImage: stickerOffsetXsPerImage,
          stickerOffsetYsPerImage: stickerOffsetYsPerImage,
          selectedFrame: selectedFrame,
          selectedLightLeak: selectedLightLeak,
          selectedThemeOverlay: selectedThemeOverlay,
          selectedBackgroundPattern: selectedBackgroundPattern,
          overlays: overlays,
        );
      } catch (e) {
        debugPrint('Primary export failed: $e');
        debugPrint('Retrying export with safer fallback settings...');

        return await _exportAttempt(
          photoPaths: photoPaths,
          imageDurations: imageDurations,
          aspectRatio: aspectRatio,
          resolution: '480p',
          transitionType: transitionType,
          transitionDuration: transitionDuration.clamp(0.5, 0.8),
          speed: speed.clamp(0.5, 2.0),
          musicPath: musicPath,
          audioTrimStart: audioTrimStart,
          audioTrimEnd: audioTrimEnd,
          overlayText: overlayText,
          textPosition: textPosition,
          textSize: textSize.clamp(20.0, 28.0),
          textColor: textColor,
          textOffsetX: textOffsetX.clamp(-240.0, 240.0),
          textOffsetY: textOffsetY.clamp(-320.0, 320.0),
          textScale: textScale.clamp(0.8, 1.6),
          brightness: brightness.clamp(-0.2, 0.2),
          contrast: contrast.clamp(0.9, 1.2),
          saturation: saturation.clamp(0.8, 1.2),
          blur: blur.clamp(0.0, 2.0),
          presetFilter: presetFilter,
          fitMode: 'contain',
          stickerPath: stickerPath,
          stickerScale: stickerScale.clamp(0.6, 1.5),
          stickerPosition: stickerPosition,
          stickerOffsetX: stickerOffsetX.clamp(-240.0, 240.0),
          stickerOffsetY: stickerOffsetY.clamp(-320.0, 320.0),
          stickerPathsPerImage: stickerPathsPerImage,
          stickerScalesPerImage: stickerScalesPerImage,
          stickerPositionsPerImage: stickerPositionsPerImage,
          stickerOffsetXsPerImage: stickerOffsetXsPerImage,
          stickerOffsetYsPerImage: stickerOffsetYsPerImage,
          selectedFrame: selectedFrame,
          selectedLightLeak: selectedLightLeak,
          selectedThemeOverlay: selectedThemeOverlay,
          selectedBackgroundPattern: selectedBackgroundPattern,
          overlays: overlays,
        );
      }
    } finally {
      _isExporting = false;
    }
  }
}