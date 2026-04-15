import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/export_service.dart';
import '../export/exported_videos_screen.dart';

class ExportProgressScreen extends StatefulWidget {
  final List<String> photoPaths;
  final List<double> imageDurations;
  final String aspectRatio;
  final String resolution;
  final double speed;
  final String transitionType;
  final double transitionDuration;
  final String? musicPath;
  final double audioTrimStart;
  final double audioTrimEnd;
  final String overlayText;
  final String textPosition;
  final double textSize;
  final String textColor;
  final double textOffsetX;
  final double textOffsetY;
  final double textScale;
  final double brightness;
  final double contrast;
  final double saturation;
  final double blur;
  final String presetFilter;
  final String fitMode;
  final String? stickerPath;
  final double stickerScale;
  final String stickerPosition;
  final double stickerOffsetX;
  final double stickerOffsetY;
  final String? selectedFrame;
  final String? selectedLightLeak;
  final String? selectedThemeOverlay;
  final String? selectedBackgroundPattern;
  final List<String?>? stickerPathsPerImage;
  final List<double>? stickerScalesPerImage;
  final List<String>? stickerPositionsPerImage;
  final List<double>? stickerOffsetXsPerImage;
  final List<double>? stickerOffsetYsPerImage;
  final List<dynamic>? overlays;

  const ExportProgressScreen({
    super.key,
    required this.photoPaths,
    required this.imageDurations,
    required this.aspectRatio,
    required this.resolution,
    required this.speed,
    required this.transitionType,
    required this.transitionDuration,
    required this.musicPath,
    required this.audioTrimStart,
    required this.audioTrimEnd,
    required this.overlayText,
    required this.textPosition,
    required this.textSize,
    required this.textColor,
    required this.textOffsetX,
    required this.textOffsetY,
    required this.textScale,
    required this.brightness,
    required this.contrast,
    required this.saturation,
    required this.blur,
    required this.presetFilter,
    required this.fitMode,
    required this.stickerPath,
    required this.stickerScale,
    required this.stickerPosition,
    required this.stickerOffsetX,
    required this.stickerOffsetY,
    required this.selectedFrame,
    required this.selectedLightLeak,
    required this.selectedThemeOverlay,
    required this.selectedBackgroundPattern,
    this.stickerPathsPerImage,
    this.stickerScalesPerImage,
    this.stickerPositionsPerImage,
    this.stickerOffsetXsPerImage,
    this.stickerOffsetYsPerImage,
    this.overlays,
  });

  @override
  State<ExportProgressScreen> createState() => _ExportProgressScreenState();
}

class _ExportProgressScreenState extends State<ExportProgressScreen> {
  final ExportService _exportService = ExportService();

  bool _isExporting = true;
  bool _isFailed = false;
  String _errorMessage = '';
  String _statusText = 'Preparing export...';
  double _progressValue = 0.08;

  @override
  void initState() {
    super.initState();
    _startExport();
  }

  Future<void> _startExport() async {
    try {
      debugPrint('selectedFrame: ${widget.selectedFrame}');
      debugPrint('selectedLightLeak: ${widget.selectedLightLeak}');
      debugPrint('selectedThemeOverlay: ${widget.selectedThemeOverlay}');
      debugPrint(
        'selectedBackgroundPattern: ${widget.selectedBackgroundPattern}',
      );
      debugPrint('overlays count: ${widget.overlays?.length ?? 0}');

      _setProgress(0.12, 'Collecting slideshow data...');
      await Future.delayed(const Duration(milliseconds: 300));

      _setProgress(0.22, 'Preparing images...');
      await Future.delayed(const Duration(milliseconds: 300));

      _setProgress(0.35, 'Applying effects and transitions...');
      await Future.delayed(const Duration(milliseconds: 300));

      _setProgress(0.52, 'Rendering video clips...');
      await Future.delayed(const Duration(milliseconds: 300));

      final outputPath = await _exportService.exportSlideshowVideo(
        photoPaths: widget.photoPaths,
        imageDurations: widget.imageDurations,
        aspectRatio: widget.aspectRatio,
        resolution: widget.resolution,
        speed: widget.speed,
        transitionType: widget.transitionType,
        transitionDuration: widget.transitionDuration,
        musicPath: widget.musicPath,
        audioTrimStart: widget.audioTrimStart,
        audioTrimEnd: widget.audioTrimEnd,
        overlayText: widget.overlayText,
        textPosition: widget.textPosition,
        textSize: widget.textSize,
        textColor: widget.textColor,
        textOffsetX: widget.textOffsetX,
        textOffsetY: widget.textOffsetY,
        textScale: widget.textScale,
        brightness: widget.brightness,
        contrast: widget.contrast,
        saturation: widget.saturation,
        blur: widget.blur,
        presetFilter: widget.presetFilter,
        fitMode: widget.fitMode,
        stickerPath: widget.stickerPath,
        stickerScale: widget.stickerScale,
        stickerPosition: widget.stickerPosition,
        stickerOffsetX: widget.stickerOffsetX,
        stickerOffsetY: widget.stickerOffsetY,
        selectedFrame: widget.selectedFrame,
        selectedLightLeak: widget.selectedLightLeak,
        selectedThemeOverlay: widget.selectedThemeOverlay,
        selectedBackgroundPattern: widget.selectedBackgroundPattern,
        stickerPathsPerImage: widget.stickerPathsPerImage,
        stickerScalesPerImage: widget.stickerScalesPerImage,
        stickerPositionsPerImage: widget.stickerPositionsPerImage,
        stickerOffsetXsPerImage: widget.stickerOffsetXsPerImage,
        stickerOffsetYsPerImage: widget.stickerOffsetYsPerImage,
        overlays: widget.overlays,
      );

      _setProgress(0.86, 'Saving exported video...');
      await Future.delayed(const Duration(milliseconds: 250));

      final outputFile = File(outputPath);
      if (!outputFile.existsSync() || outputFile.lengthSync() == 0) {
        throw Exception('Final exported file not created properly');
      }

      _setProgress(1.0, 'Export complete');
      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const ExportedVideosScreen(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isExporting = false;
        _isFailed = true;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _statusText = 'Export failed';
      });
    }
  }

  void _setProgress(double value, String text) {
    if (!mounted) return;

    setState(() {
      _progressValue = value;
      _statusText = text;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: !_isExporting,
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: !_isExporting,
          title: Text(
            _isFailed ? 'Export Failed' : 'Exporting Video',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          centerTitle: true,
          iconTheme: IconThemeData(color: colorScheme.onSurface),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: colorScheme.outlineVariant),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(
                              theme.brightness == Brightness.dark ? 0.22 : 0.06,
                            ),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 94,
                            height: 94,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: _isFailed
                                    ? const [
                                  Color(0xFFFF6B6B),
                                  Color(0xFFFF8E8E),
                                ]
                                    : const [
                                  Color(0xFF6C63FF),
                                  Color(0xFF8E7CFF),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: (_isFailed
                                      ? const Color(0xFFFF6B6B)
                                      : const Color(0xFF6C63FF))
                                      .withOpacity(0.22),
                                  blurRadius: 22,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: _isFailed
                                ? const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 44,
                            )
                                : const Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(
                                strokeWidth: 3.2,
                                valueColor:
                                AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            _isFailed
                                ? 'Export Could Not Complete'
                                : 'Creating Your Video',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _isFailed
                                ? 'There was a problem while exporting your slideshow. You can go back and try again.'
                                : 'Please wait while your slideshow is being processed and saved locally.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              color: colorScheme.onSurface.withOpacity(0.65),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: colorScheme.outlineVariant,
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.video_settings_rounded,
                                      color: Color(0xFF6C63FF),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _statusText,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: colorScheme.onSurface,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${(_progressValue * 100).round()}%',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF6C63FF),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                LinearProgressIndicator(
                                  value: _isFailed ? 0 : _progressValue,
                                  minHeight: 9,
                                  borderRadius: BorderRadius.circular(20),
                                  backgroundColor:
                                  colorScheme.outlineVariant.withOpacity(
                                    theme.brightness == Brightness.dark
                                        ? 0.45
                                        : 1.0,
                                  ),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _isFailed
                                        ? const Color(0xFFFF6B6B)
                                        : const Color(0xFF6C63FF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          _ExportInfoChipRow(
                            ratio: widget.aspectRatio,
                            resolution: widget.resolution,
                            speed: widget.speed,
                          ),
                          if (_isFailed) ...[
                            const SizedBox(height: 18),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: theme.brightness == Brightness.dark
                                    ? Colors.red.withOpacity(0.14)
                                    : const Color(0xFFFFF5F5),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: theme.brightness == Brightness.dark
                                      ? Colors.red.withOpacity(0.35)
                                      : const Color(0xFFFFD6D6),
                                ),
                              ),
                              child: Text(
                                _errorMessage.isEmpty
                                    ? 'Unknown export error'
                                    : _errorMessage,
                                style: TextStyle(
                                  color: theme.brightness == Brightness.dark
                                      ? const Color(0xFFFFB4AB)
                                      : const Color(0xFFB42318),
                                  height: 1.45,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (_isFailed)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                            side: BorderSide(
                              color: colorScheme.outlineVariant,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            foregroundColor: colorScheme.onSurface,
                          ),
                          child: const Text(
                            'Back',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isExporting = true;
                              _isFailed = false;
                              _errorMessage = '';
                              _statusText = 'Preparing export...';
                              _progressValue = 0.08;
                            });
                            _startExport();
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                            backgroundColor: const Color(0xFF6C63FF),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Try Again',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExportInfoChipRow extends StatelessWidget {
  final String ratio;
  final String resolution;
  final double speed;

  const _ExportInfoChipRow({
    required this.ratio,
    required this.resolution,
    required this.speed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ExportInfoChip(
            icon: Icons.crop_rounded,
            label: ratio,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ExportInfoChip(
            icon: Icons.high_quality_rounded,
            label: resolution,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ExportInfoChip(
            icon: Icons.speed_rounded,
            label: '${speed.toStringAsFixed(1)}x',
          ),
        ),
      ],
    );
  }
}

class _ExportInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ExportInfoChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF6C63FF)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.2,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface.withOpacity(0.82),
              ),
            ),
          ),
        ],
      ),
    );
  }
}