import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/export_service.dart';
import '../../core/storage/local_storage_service.dart';
import '../export/export_progress_screen.dart';
import '../project_editor/controller/editor_provider.dart';
import '../projects/my_projects_screen.dart';

class PreviewScreen extends StatefulWidget {
  final List<String> imagePaths;
  final String? musicPath;
  final String ratio;
  final String resolution;
  final double speed;
  final String transition;
  final List<double> imageDurations;
  final double transitionDuration;
  final double audioTrimStart;
  final double audioTrimEnd;
  final String overlayText;
  final String textPosition;
  final double textSize;
  final String textColor;

  const PreviewScreen({
    super.key,
    required this.imagePaths,
    required this.musicPath,
    required this.ratio,
    required this.resolution,
    required this.speed,
    required this.transition,
    required this.imageDurations,
    required this.transitionDuration,
    required this.audioTrimStart,
    required this.audioTrimEnd,
    required this.overlayText,
    required this.textPosition,
    required this.textSize,
    required this.textColor,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final PageController _pageController = PageController();

  bool _isExporting = false;
  bool _isPlaying = false;

  int _currentIndex = 0;
  double _currentElapsedInSlide = 0.0;
  double _globalProgress = 0.0;

  Timer? _ticker;

  @override
  void initState() {
    super.initState();

    final provider = context.read<EditorProvider>();

    if (provider.photoPaths.isEmpty && widget.imagePaths.isNotEmpty) {
      provider.setPhotos(widget.imagePaths);
      provider.setMusic(widget.musicPath);
      provider.setAspectRatio(widget.ratio);
      provider.setResolution(widget.resolution);
      provider.setSpeed(widget.speed);
      provider.setTransitionType(widget.transition);
      provider.setTransitionDuration(widget.transitionDuration);
      provider.setAudioTrim(
        start: widget.audioTrimStart,
        end: widget.audioTrimEnd,
      );
      provider.setOverlayText(widget.overlayText);
      provider.setTextPosition(widget.textPosition);
      provider.setTextSize(widget.textSize);
      provider.setTextColor(widget.textColor);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  double _getAspectRatioValue(String ratio) {
    switch (ratio) {
      case '1:1':
        return 1.0;
      case '4:5':
        return 4 / 5;
      case '16:9':
        return 16 / 9;
      case '9:16':
      default:
        return 9 / 16;
    }
  }

  double _getSlideDuration(EditorProvider provider, int index) {
    if (index < 0 || index >= provider.imageDurations.length) return 3.0;
    final raw = provider.imageDurations[index];
    final speed = provider.speed <= 0 ? 1.0 : provider.speed;
    return raw / speed;
  }

  double _getTotalDuration(EditorProvider provider) {
    if (provider.photoPaths.isEmpty) return 0.0;

    double total = 0.0;
    for (int i = 0; i < provider.photoPaths.length; i++) {
      total += _getSlideDuration(provider, i);
    }

    if (provider.photoPaths.length > 1) {
      total += (provider.photoPaths.length - 1) *
          (provider.transitionDuration / (provider.speed <= 0 ? 1.0 : provider.speed));
    }

    return total;
  }

  double _getCompletedDurationBefore(EditorProvider provider, int index) {
    double done = 0.0;

    for (int i = 0; i < index; i++) {
      done += _getSlideDuration(provider, i);
      if (i < provider.photoPaths.length - 1) {
        done += provider.transitionDuration /
            (provider.speed <= 0 ? 1.0 : provider.speed);
      }
    }

    return done;
  }

  String _formatSeconds(double seconds) {
    final totalSeconds = seconds.round();
    final minutes = totalSeconds ~/ 60;
    final remainingSeconds = totalSeconds % 60;
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Color _getTextColor(String color) {
    switch (color.toLowerCase()) {
      case 'black':
        return Colors.black;
      case 'red':
        return Colors.red;
      case 'yellow':
        return Colors.yellow;
      case 'blue':
        return Colors.blue;
      case 'white':
      default:
        return Colors.white;
    }
  }

  Future<void> _saveDraft() async {
    final provider = context.read<EditorProvider>();

    try {
      if (provider.photoPaths.isEmpty) {
        _showMessage('Please select photos first');
        return;
      }

      final project = provider.toProjectModel();
      await LocalStorageService().saveProject(project);

      if (!mounted) return;


      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const MyProjectsScreen(),
        ),
            (route) => false,
      );
    } catch (e) {
      _showMessage('Failed to save draft: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Text(message),
      ),
    );
  }

  void _play(EditorProvider provider) {
    if (provider.photoPaths.isEmpty) return;
    if (_isPlaying) return;

    setState(() {
      _isPlaying = true;
    });

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;

      final totalDuration = _getTotalDuration(provider);
      if (totalDuration <= 0) return;

      final currentSlideDuration = _getSlideDuration(provider, _currentIndex);

      setState(() {
        _currentElapsedInSlide += 0.1;

        final completedBefore =
        _getCompletedDurationBefore(provider, _currentIndex);
        _globalProgress =
            ((completedBefore + _currentElapsedInSlide) / totalDuration)
                .clamp(0.0, 1.0);
      });

      if (_currentElapsedInSlide >= currentSlideDuration) {
        if (_currentIndex < provider.photoPaths.length - 1) {
          _currentIndex += 1;
          _currentElapsedInSlide = 0.0;

          _pageController.animateToPage(
            _currentIndex,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          );
        } else {
          _pause();
          setState(() {
            _globalProgress = 1.0;
          });
        }
      }
    });
  }

  void _pause() {
    _ticker?.cancel();
    _ticker = null;

    if (mounted) {
      setState(() {
        _isPlaying = false;
      });
    }
  }

  void _restart(EditorProvider provider) {
    _pause();

    setState(() {
      _currentIndex = 0;
      _currentElapsedInSlide = 0.0;
      _globalProgress = 0.0;
    });

    if (provider.photoPaths.isNotEmpty) {
      _pageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _exportVideo(EditorProvider provider) async {
    String? safeStickerPath = provider.selectedSticker;
    if (safeStickerPath != null && safeStickerPath.trim().isEmpty) {
      safeStickerPath = null;
    }

    final stickerPathsPerImage = List<String?>.generate(
      provider.photoPaths.length,
          (index) {
        final stickers = provider.getStickersForImage(index);
        if (stickers.isEmpty) return safeStickerPath;

        final firstSticker = stickers.first;
        return _readDynamicString(
          firstSticker,
          ['path', 'imagePath', 'assetPath', 'stickerPath'],
        ) ??
            safeStickerPath;
      },
    );

    final stickerScalesPerImage = List<double>.generate(
      provider.photoPaths.length,
          (index) {
        final stickers = provider.getStickersForImage(index);
        if (stickers.isEmpty) return provider.stickerLiveScale;

        final firstSticker = stickers.first;
        return _readDynamicDouble(firstSticker, ['scale']) ??
            provider.stickerLiveScale;
      },
    );

    final stickerPositionsPerImage = List<String>.generate(
      provider.photoPaths.length,
          (index) => provider.stickerPosition,
    );

    final stickerOffsetXsPerImage = List<double>.generate(
      provider.photoPaths.length,
          (index) {
        final stickers = provider.getStickersForImage(index);
        if (stickers.isEmpty) return provider.stickerOffset.dx;

        final firstSticker = stickers.first;
        return _readDynamicDouble(firstSticker, ['x', 'offsetX', 'left']) ??
            provider.stickerOffset.dx;
      },
    );

    final stickerOffsetYsPerImage = List<double>.generate(
      provider.photoPaths.length,
          (index) {
        final stickers = provider.getStickersForImage(index);
        if (stickers.isEmpty) return provider.stickerOffset.dy;

        final firstSticker = stickers.first;
        return _readDynamicDouble(firstSticker, ['y', 'offsetY', 'top']) ??
            provider.stickerOffset.dy;
      },
    );

    if (!mounted) return;

    setState(() {
      _isExporting = true;
    });

    try {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ExportProgressScreen(
            photoPaths: provider.photoPaths,
            imageDurations: provider.imageDurations,
            aspectRatio: provider.aspectRatio,
            resolution: provider.resolution,
            speed: provider.speed,
            transitionType: provider.transitionType,
            transitionDuration: provider.transitionDuration,
            musicPath: provider.musicPath,
            audioTrimStart: provider.audioTrimStart,
            audioTrimEnd: provider.audioTrimEnd,
            overlayText: provider.overlayText,
            textPosition: provider.textPosition,
            textSize: provider.textSize,
            textColor: provider.textColor,
            textOffsetX: provider.textOffset.dx,
            textOffsetY: provider.textOffset.dy,
            textScale: provider.textScale,
            brightness: provider.brightness,
            contrast: provider.contrast,
            saturation: provider.saturation,
            blur: (provider.filterSettings['blur'] as num?)?.toDouble() ?? 0.0,
            presetFilter:
            (provider.filterSettings['preset'] as String?) ?? 'normal',
            fitMode:
            (provider.filterSettings['fitMode'] as String?) ?? 'cover',
            stickerPath: safeStickerPath,
            stickerScale: provider.stickerLiveScale,
            stickerPosition: provider.stickerPosition,
            stickerOffsetX: provider.stickerOffset.dx,
            stickerOffsetY: provider.stickerOffset.dy,
            stickerPathsPerImage: stickerPathsPerImage,
            stickerScalesPerImage: stickerScalesPerImage,
            stickerPositionsPerImage: stickerPositionsPerImage,
            stickerOffsetXsPerImage: stickerOffsetXsPerImage,
            stickerOffsetYsPerImage: stickerOffsetYsPerImage,
            selectedFrame:
            provider.filterSettings['selectedFrame'] as String?,
            selectedLightLeak:
            provider.filterSettings['selectedLightLeak'] as String?,
            selectedThemeOverlay:
            provider.filterSettings['selectedThemeOverlay'] as String?,
            selectedBackgroundPattern:
            provider.filterSettings['selectedPattern'] as String?,
            overlays: provider.overlays,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  Widget _buildPreviewCanvas(EditorProvider provider, BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final onSurface = theme.colorScheme.onSurface;

    if (provider.photoPaths.isEmpty) {
      return AspectRatio(
        aspectRatio: _getAspectRatioValue(provider.aspectRatio),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Text(
            'No photos selected',
            style: TextStyle(
              color: onSurface.withOpacity(0.65),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: _getAspectRatioValue(provider.aspectRatio),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Container(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: provider.photoPaths.length,
                onPageChanged: (index) {
                  provider.setCurrentImageIndex(index);
                  setState(() {
                    _currentIndex = index;
                    _currentElapsedInSlide = 0.0;
                  });
                },
                itemBuilder: (_, index) {
                  return _buildSinglePreviewPage(provider, index);
                },
              ),
              Positioned(
                top: 14,
                left: 14,
                child: _glassChip(
                  'Photo ${_currentIndex + 1}/${provider.photoPaths.length}',
                ),
              ),
              Positioned(
                top: 14,
                right: 14,
                child: _glassChip(
                  '${provider.aspectRatio} • ${provider.resolution}',
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.42),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Speed ${provider.speed.toStringAsFixed(1)}x • ${provider.transitionType}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.play_circle_fill_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSinglePreviewPage(EditorProvider provider, int index) {
    final imagePath = provider.photoPaths[index];

    return Stack(
      fit: StackFit.expand,
      children: [
        _buildFilteredBaseImage(provider, imagePath),
        _buildBackgroundPatternLayer(provider),
        _buildExtraOverlaysLayer(provider),
        _buildOverlayListLayer(provider),
        _buildTextLayer(provider),
        _buildSelectedStickerLayer(provider),
        _buildStickerItemsLayer(provider, index),
      ],
    );
  }

  Widget _buildFilteredBaseImage(EditorProvider provider, String imagePath) {
    final contrast = provider.contrast;
    final brightnessShift = provider.brightness * 255.0;
    final saturation = provider.saturation;

    final saturationMatrix = <double>[
      0.213 + 0.787 * saturation,
      0.715 - 0.715 * saturation,
      0.072 - 0.072 * saturation,
      0,
      brightnessShift,
      0.213 - 0.213 * saturation,
      0.715 + 0.285 * saturation,
      0.072 - 0.072 * saturation,
      0,
      brightnessShift,
      0.213 - 0.213 * saturation,
      0.715 - 0.715 * saturation,
      0.072 + 0.928 * saturation,
      0,
      brightnessShift,
      0,
      0,
      0,
      1,
      0,
    ];

    final contrastMatrix = <double>[
      contrast, 0, 0, 0, brightnessShift,
      0, contrast, 0, 0, brightnessShift,
      0, 0, contrast, 0, brightnessShift,
      0, 0, 0, 1, 0,
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        ColorFiltered(
          colorFilter: ColorFilter.matrix(contrastMatrix),
          child: ColorFiltered(
            colorFilter: ColorFilter.matrix(saturationMatrix),
            child: Image(
              image: ResizeImage(
                FileImage(File(imagePath)),
                width: 1080,
              ),
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) {
                return Container(
                  color: Colors.grey.shade300,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image, size: 40),
                );
              },
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.black.withOpacity(0.14),
                Colors.transparent,
                Colors.black.withOpacity(0.18),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBackgroundPatternLayer(EditorProvider provider) {
    final patternPath = provider.filterSettings['selectedPattern'] as String?;
    if (patternPath == null || patternPath.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: Opacity(
        opacity: 0.22,
        child: _buildImageByPath(
          patternPath,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildExtraOverlaysLayer(EditorProvider provider) {
    final framePath = provider.filterSettings['selectedFrame'] as String?;
    final lightLeakPath = provider.filterSettings['selectedLightLeak'] as String?;
    final themeOverlayPath =
    provider.filterSettings['selectedThemeOverlay'] as String?;

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (framePath != null && framePath.trim().isNotEmpty)
            _buildImageByPath(framePath, fit: BoxFit.cover),
          if (themeOverlayPath != null && themeOverlayPath.trim().isNotEmpty)
            Opacity(
              opacity: 0.85,
              child: _buildImageByPath(themeOverlayPath, fit: BoxFit.cover),
            ),
          if (lightLeakPath != null && lightLeakPath.trim().isNotEmpty)
            Opacity(
              opacity: 0.55,
              child: _buildImageByPath(lightLeakPath, fit: BoxFit.cover),
            ),
        ],
      ),
    );
  }

  Widget _buildOverlayListLayer(EditorProvider provider) {
    if (provider.overlays.isEmpty) return const SizedBox.shrink();

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: provider.overlays.map((overlay) {
          final path = _readDynamicString(
            overlay,
            ['path', 'imagePath', 'assetPath', 'overlayPath'],
          );

          if (path == null || path.trim().isEmpty) {
            return const SizedBox.shrink();
          }

          final opacity = _readDynamicDouble(
            overlay,
            ['opacity'],
          ) ??
              1.0;

          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: _buildImageByPath(path, fit: BoxFit.cover),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTextLayer(EditorProvider provider) {
    final hasText = provider.overlayText.trim().isNotEmpty;
    if (!hasText) return const SizedBox.shrink();

    Alignment alignment;
    switch (provider.textPosition.toLowerCase()) {
      case 'top':
        alignment = Alignment.topCenter;
        break;
      case 'center':
        alignment = Alignment.center;
        break;
      case 'bottom':
      default:
        alignment = Alignment.bottomCenter;
        break;
    }

    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Transform.translate(
          offset: provider.textOffset,
          child: Transform.scale(
            scale: provider.textScale,
            child: Text(
              provider.overlayText,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _getTextColor(provider.textColor),
                fontSize: provider.textSize,
                fontWeight: FontWeight.w800,
                shadows: const [
                  Shadow(
                    blurRadius: 10,
                    color: Colors.black87,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedStickerLayer(EditorProvider provider) {
    final hasSticker =
        provider.selectedSticker != null && provider.selectedSticker!.trim().isNotEmpty;

    if (!hasSticker) return const SizedBox.shrink();

    return Center(
      child: Transform.translate(
        offset: provider.stickerOffset,
        child: Transform.scale(
          scale: provider.stickerLiveScale,
          child: _buildImageByPath(
            provider.selectedSticker!,
            width: 84,
            height: 84,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Widget _buildStickerItemsLayer(EditorProvider provider, int index) {
    final stickers = provider.getStickersForImage(index);
    if (stickers.isEmpty) return const SizedBox.shrink();

    return Stack(
      children: stickers.map((sticker) {
        final path = _readDynamicString(
          sticker,
          ['path', 'imagePath', 'assetPath', 'stickerPath'],
        );
        if (path == null || path.trim().isEmpty) {
          return const SizedBox.shrink();
        }

        final dx = _readDynamicDouble(sticker, ['x', 'offsetX', 'left']) ?? 0.0;
        final dy = _readDynamicDouble(sticker, ['y', 'offsetY', 'top']) ?? 0.0;
        final width = _readDynamicDouble(sticker, ['width']) ?? 84.0;
        final height = _readDynamicDouble(sticker, ['height']) ?? 84.0;
        final scale = _readDynamicDouble(sticker, ['scale']) ?? 1.0;
        final opacity =
        (_readDynamicDouble(sticker, ['opacity']) ?? 1.0).clamp(0.0, 1.0);

        return Positioned(
          left: dx,
          top: dy,
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.center,
              child: _buildImageByPath(
                path,
                width: width,
                height: height,
                fit: BoxFit.contain,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildImageByPath(
      String path, {
        BoxFit fit = BoxFit.cover,
        double? width,
        double? height,
      }) {
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        width: width,
        height: height,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    }

    return Image.file(
      File(path),
      fit: fit,
      width: width,
      height: height,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }

  String? _readDynamicString(dynamic source, List<String> keys) {
    for (final key in keys) {
      try {
        final value = (source as dynamic)
            .toMap is Function
            ? (source as dynamic).toMap()[key]
            : null;
        if (value is String && value.trim().isNotEmpty) return value;
      } catch (_) {}

      try {
        final value = (source as dynamic).__getattribute__(key);
        if (value is String && value.trim().isNotEmpty) return value;
      } catch (_) {}

      try {
        final value = (source as dynamic)[key];
        if (value is String && value.trim().isNotEmpty) return value;
      } catch (_) {}

      try {
        final dynamic value = switch (key) {
          'path' => (source as dynamic).path,
          'imagePath' => (source as dynamic).imagePath,
          'assetPath' => (source as dynamic).assetPath,
          'overlayPath' => (source as dynamic).overlayPath,
          'stickerPath' => (source as dynamic).stickerPath,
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
        final value = (source as dynamic)
            .toMap is Function
            ? (source as dynamic).toMap()[key]
            : null;
        if (value is num) return value.toDouble();
      } catch (_) {}

      try {
        final value = (source as dynamic)[key];
        if (value is num) return value.toDouble();
      } catch (_) {}

      try {
        final dynamic value = switch (key) {
          'x' => (source as dynamic).x,
          'y' => (source as dynamic).y,
          'left' => (source as dynamic).left,
          'top' => (source as dynamic).top,
          'width' => (source as dynamic).width,
          'height' => (source as dynamic).height,
          'scale' => (source as dynamic).scale,
          'opacity' => (source as dynamic).opacity,
          'offsetX' => (source as dynamic).offsetX,
          'offsetY' => (source as dynamic).offsetY,
          _ => null,
        };
        if (value is num) return value.toDouble();
      } catch (_) {}
    }
    return null;
  }

  Widget _glassChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.32),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildSlideTimeline(EditorProvider provider) {
    final theme = Theme.of(context);

    return Column(
      children: [
        LinearProgressIndicator(
          value: _globalProgress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(20),
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF6C63FF)),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 74,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: provider.photoPaths.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final isActive = index == _currentIndex;
              final slideDuration = _getSlideDuration(provider, index);

              return GestureDetector(
                onTap: () {
                  _pause();
                  provider.setCurrentImageIndex(index);

                  setState(() {
                    _currentIndex = index;
                    _currentElapsedInSlide = 0.0;
                    final total = _getTotalDuration(provider);
                    final done = _getCompletedDurationBefore(provider, index);
                    _globalProgress =
                    total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
                  });

                  _pageController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 82,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isActive
                          ? const Color(0xFF6C63FF)
                          : theme.colorScheme.outlineVariant,
                      width: isActive ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(provider.photoPaths[index]),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${slideDuration.toStringAsFixed(1)}s',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isActive
                              ? const Color(0xFF6C63FF)
                              : theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EditorProvider>();
    final totalDuration = _getTotalDuration(provider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Video Preview',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        actions: [
          TextButton.icon(
            onPressed: _saveDraft,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Save'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF6C63FF),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 120),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF6C63FF),
                      Color(0xFF8E7CFF),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6C63FF).withOpacity(0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Final Slideshow Preview',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Play, pause and restart your slideshow before exporting. Review applied music, transition, ratio and output settings.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.88),
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _TopChip(label: '${provider.photoPaths.length} Photos'),
                        _TopChip(label: provider.aspectRatio),
                        _TopChip(label: provider.resolution),
                        _TopChip(label: '${provider.speed.toStringAsFixed(1)}x'),
                      ],
                    ),
                    const SizedBox(height: 18),
                    RepaintBoundary(
                      child: _buildPreviewCanvas(provider, context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Playback Controls',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: provider.photoPaths.isEmpty
                                ? null
                                : () => _restart(provider),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              side: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                            icon: const Icon(Icons.restart_alt_rounded),
                            label: const Text(
                              'Restart',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: provider.photoPaths.isEmpty
                                ? null
                                : () {
                              if (_isPlaying) {
                                _pause();
                              } else {
                                _play(provider);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              backgroundColor: const Color(0xFF6C63FF),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            icon: Icon(
                              _isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(
                              _isPlaying ? 'Pause' : 'Play',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildSlideTimeline(provider),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Preview Details',
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Music',
                      value: provider.musicPath == null || provider.musicPath!.isEmpty
                          ? 'None'
                          : 'Added',
                    ),
                    const SizedBox(height: 10),
                    _SummaryRow(
                      label: 'Transition',
                      value:
                      '${provider.transitionType} (${provider.transitionDuration.toStringAsFixed(1)}s)',
                    ),
                    const SizedBox(height: 10),
                    _SummaryRow(
                      label: 'Audio Trim',
                      value:
                      '${_formatSeconds(provider.audioTrimStart)} - ${_formatSeconds(provider.audioTrimEnd)}',
                    ),
                    const SizedBox(height: 10),
                    _SummaryRow(
                      label: 'Total Duration',
                      value: _formatSeconds(totalDuration),
                      highlighted: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withOpacity(0.97),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 18,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isExporting ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          side: BorderSide(color: theme.colorScheme.outlineVariant),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          foregroundColor: theme.colorScheme.onSurface,
                        ),
                        child: const Text(
                          'Back',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isExporting ? null : () => _exportVideo(provider),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: const Color(0xFF6C63FF),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: _isExporting
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                            : const Icon(Icons.video_file_outlined),
                        label: Text(
                          _isExporting ? 'Exporting...' : 'Export Video',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopChip extends StatelessWidget {
  final String label;

  const _TopChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlighted;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: highlighted
                ? const Color(0xFF6C63FF)
                : theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}