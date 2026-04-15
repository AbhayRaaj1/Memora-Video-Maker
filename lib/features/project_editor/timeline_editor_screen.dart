import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../music/music_selection_screen.dart';
import 'controller/editor_provider.dart';

class TimelineEditorScreen extends StatefulWidget {
  final List<String> photoPaths;

  const TimelineEditorScreen({
    super.key,
    required this.photoPaths,
  });

  @override
  State<TimelineEditorScreen> createState() => _TimelineEditorScreenState();
}

class _TimelineEditorScreenState extends State<TimelineEditorScreen> {
  late List<String> photoPaths;
  late List<double> imageDurations;

  final PageController _previewController =
  PageController(viewportFraction: 0.88);

  Timer? _slideshowTimer;
  bool isPreviewPlaying = false;
  int currentPreviewIndex = 0;

  @override
  void initState() {
    super.initState();

    final provider = context.read<EditorProvider>();

    photoPaths = List<String>.from(widget.photoPaths);

    if (provider.imageDurations.length == photoPaths.length &&
        photoPaths.isNotEmpty) {
      imageDurations = List<double>.from(provider.imageDurations);
    } else {
      imageDurations = List<double>.filled(photoPaths.length, 3.0);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncProvider();
    });
  }

  @override
  void dispose() {
    _stopSlideshow(updateUi: false);
    _previewController.dispose();
    super.dispose();
  }

  void _syncProvider() {
    final provider = context.read<EditorProvider>();

    provider.setPhotos(photoPaths);

    for (int i = 0; i < imageDurations.length; i++) {
      provider.setImageDuration(i, imageDurations[i]);
    }
  }

  void reorderImages(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }

      final movedPhoto = photoPaths.removeAt(oldIndex);
      photoPaths.insert(newIndex, movedPhoto);

      final movedDuration = imageDurations.removeAt(oldIndex);
      imageDurations.insert(newIndex, movedDuration);

      if (currentPreviewIndex >= photoPaths.length) {
        currentPreviewIndex = photoPaths.isEmpty ? 0 : photoPaths.length - 1;
      }
    });

    _syncProvider();
  }

  void increaseDuration(int index) {
    setState(() {
      imageDurations[index] = (imageDurations[index] + 0.5).clamp(1.0, 10.0);
    });
    _syncProvider();
  }

  void decreaseDuration(int index) {
    setState(() {
      imageDurations[index] = (imageDurations[index] - 0.5).clamp(1.0, 10.0);
    });
    _syncProvider();
  }

  void changeDurationDirectly(int index, double value) {
    setState(() {
      imageDurations[index] = value.clamp(1.0, 10.0);
    });
    _syncProvider();
  }

  void _togglePreviewPlayback() {
    if (photoPaths.isEmpty) return;

    if (isPreviewPlaying) {
      _stopSlideshow();
    } else {
      _startSlideshow();
    }
  }

  void _startSlideshow() {
    if (photoPaths.isEmpty) return;

    _stopSlideshow();

    setState(() {
      isPreviewPlaying = true;
    });

    _playCurrentSlide();
  }

  void _playCurrentSlide() {
    if (!mounted || photoPaths.isEmpty || !isPreviewPlaying) return;

    final targetIndex = currentPreviewIndex.clamp(0, photoPaths.length - 1);

    try {
      _previewController.animateToPage(
        targetIndex,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } catch (_) {
      return;
    }

    final currentDuration = imageDurations[targetIndex];
    final waitDuration = Duration(
      milliseconds: (currentDuration * 1000).round(),
    );

    _slideshowTimer = Timer(waitDuration, () {
      if (!mounted || !isPreviewPlaying) return;

      if (currentPreviewIndex < photoPaths.length - 1) {
        setState(() {
          currentPreviewIndex += 1;
        });
        _playCurrentSlide();
      } else {
        setState(() {
          currentPreviewIndex = 0;
          isPreviewPlaying = false;
        });
      }
    });
  }

  void _stopSlideshow({bool updateUi = true}) {
    _slideshowTimer?.cancel();
    _slideshowTimer = null;

    if (updateUi && mounted) {
      setState(() {
        isPreviewPlaying = false;
      });
    } else {
      isPreviewPlaying = false;
    }
  }

  void _restartPreview() {
    if (photoPaths.isEmpty) return;

    _stopSlideshow();

    setState(() {
      currentPreviewIndex = 0;
    });

    _previewController.animateToPage(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  void goNext() {
    if (photoPaths.isEmpty) {
      _showMessage('Please select at least one image');
      return;
    }

    _syncProvider();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MusicSelectionScreen(),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final totalDuration =
    imageDurations.fold<double>(0, (sum, item) => sum + item);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        title: Text(
          'Timeline Editor',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: IconThemeData(color: colorScheme.onSurface),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              children: [
                _buildPreviewSection(totalDuration),
                const SizedBox(height: 16),
                _buildTimelineSection(),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: ElevatedButton(
                onPressed: goNext,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(58),
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Next',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewSection(double totalDuration) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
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
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Slideshow Flow Preview',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Preview the sequence and timing before moving to music selection.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          AspectRatio(
            aspectRatio: 9 / 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.18),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white24),
              ),
              child: photoPaths.isEmpty
                  ? const Center(
                child: Text(
                  'No photos available',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
                  : ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: PageView.builder(
                  controller: _previewController,
                  itemCount: photoPaths.length,
                  onPageChanged: (index) {
                    setState(() {
                      currentPreviewIndex = index;
                    });
                  },
                  itemBuilder: (_, index) {
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(
                          File(photoPaths[index]),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return Container(
                              color: Colors.black12,
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.broken_image_rounded,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                              ),
                            );
                          },
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withOpacity(0.55),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Photo ${index + 1}',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Duration: ${imageDurations[index].toStringAsFixed(1)}s',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _PreviewChip(
                icon: Icons.photo_library_outlined,
                label: '${photoPaths.length} Photos',
              ),
              const SizedBox(width: 8),
              _PreviewChip(
                icon: Icons.timer_outlined,
                label: '${totalDuration.toStringAsFixed(1)}s total',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _restartPreview,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Restart'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _togglePreviewPlayback,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF5B52F5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: Icon(
                    isPreviewPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    isPreviewPlaying ? 'Pause Preview' : 'Play Preview',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (photoPaths.isNotEmpty)
            Row(
              children: List.generate(photoPaths.length, (index) {
                final isActive = index == currentPreviewIndex;
                return Expanded(
                  child: Container(
                    margin: EdgeInsets.only(
                      right: index == photoPaths.length - 1 ? 0 : 6,
                    ),
                    height: isActive ? 8 : 5,
                    decoration: BoxDecoration(
                      color: isActive ? Colors.white : Colors.white38,
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildTimelineSection() {
    return _SectionCard(
      title: 'Sequence Builder',
      subtitle: 'Manage photo order and set timing for each slide.',
      child: photoPaths.isEmpty
          ?Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Text(
            'No photos selected yet',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.65),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      )
          : ReorderableListView.builder(
        itemCount: photoPaths.length,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        onReorder: reorderImages,
        itemBuilder: (_, index) {
          return _TimelineTile(
            key: ValueKey('${photoPaths[index]}_$index'),
            imagePath: photoPaths[index],
            index: index,
            duration: imageDurations[index],
            onIncrease: () => increaseDuration(index),
            onDecrease: () => decreaseDuration(index),
            onDurationChanged: (value) =>
                changeDurationDirectly(index, value),
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              theme.brightness == Brightness.dark ? 0.22 : 0.06,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15.5,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _PreviewChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _PreviewChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white24,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.65),
                  fontSize: 12.8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  final String imagePath;
  final int index;
  final double duration;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final ValueChanged<double> onDurationChanged;

  const _TimelineTile({
    super.key,
    required this.imagePath,
    required this.index,
    required this.duration,
    required this.onIncrease,
    required this.onDecrease,
    required this.onDurationChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(imagePath),
              width: 78,
              height: 96,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return Container(
                  width: 78,
                  height: 96,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_rounded),
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Photo ${index + 1}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Display duration: ${duration.toStringAsFixed(1)} sec',
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 12.8,
                  ),
                ),
                const SizedBox(height: 8),
                Slider(
                  value: duration,
                  min: 1.0,
                  max: 10.0,
                  divisions: 18,
                  label: '${duration.toStringAsFixed(1)} sec',
                  onChanged: onDurationChanged,
                ),
                Row(
                  children: [
                    _MiniButton(
                      icon: Icons.remove_rounded,
                      onTap: onDecrease,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Text(
                          '${duration.toStringAsFixed(1)} sec',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1D29),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MiniButton(
                      icon: Icons.add_rounded,
                      onTap: onIncrease,
                    ),
                    const SizedBox(width: 8),
                    ReorderableDragStartListener(
                      index: index,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Icon(
                          Icons.drag_handle_rounded,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.75),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MiniButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Icon(
          icon,
          color: theme.colorScheme.onSurface.withOpacity(0.75),
        ),
      ),
    );
  }
}