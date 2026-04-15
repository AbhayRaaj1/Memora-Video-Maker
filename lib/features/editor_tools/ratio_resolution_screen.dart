import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../preview/preview_screen.dart';
import '../project_editor/controller/editor_provider.dart';

class RatioResolutionScreen extends StatefulWidget {
  const RatioResolutionScreen({super.key});

  @override
  State<RatioResolutionScreen> createState() => _RatioResolutionScreenState();
}

class _RatioResolutionScreenState extends State<RatioResolutionScreen> {
  String selectedRatio = '9:16';
  String selectedResolution = '720p';

  final List<Map<String, String>> ratioOptions = const [
    {
      'label': '1:1',
      'value': '1:1',
      'desc': 'Square post format',
    },
    {
      'label': '4:5',
      'value': '4:5',
      'desc': 'Portrait social post',
    },
    {
      'label': '16:9',
      'value': '16:9',
      'desc': 'Landscape video',
    },
    {
      'label': '9:16',
      'value': '9:16',
      'desc': 'Reels / Shorts style',
    },
  ];

  final List<Map<String, String>> resolutionOptions = const [
    {
      'label': '480p',
      'value': '480p',
      'desc': 'Light export size',
    },
    {
      'label': '720p',
      'value': '720p',
      'desc': 'Balanced quality',
    },
    {
      'label': '1080p',
      'value': '1080p',
      'desc': 'High quality export',
    },
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<EditorProvider>();

      setState(() {
        selectedRatio =
        provider.aspectRatio.trim().isEmpty ? '9:16' : provider.aspectRatio;
        selectedResolution =
        provider.resolution.trim().isEmpty ? '720p' : provider.resolution;
      });
    });
  }

  void _syncProvider() {
    final provider = context.read<EditorProvider>();
    provider.setAspectRatio(selectedRatio);
    provider.setResolution(selectedResolution);
  }

  void _selectRatio(String value) {
    setState(() {
      selectedRatio = value;
    });
    _syncProvider();
  }

  void _selectResolution(String value) {
    setState(() {
      selectedResolution = value;
    });
    _syncProvider();
  }

  void _resetFormat() {
    setState(() {
      selectedRatio = '9:16';
      selectedResolution = '720p';
    });
    _syncProvider();
  }

  double _getAspectRatioValue() {
    switch (selectedRatio) {
      case '1:1':
        return 1 / 1;
      case '4:5':
        return 4 / 5;
      case '16:9':
        return 16 / 9;
      case '9:16':
      default:
        return 9 / 16;
    }
  }

  String _getFormatDescription() {
    switch (selectedRatio) {
      case '1:1':
        return 'Best for square social posts';
      case '4:5':
        return 'Portrait layout with better feed coverage';
      case '16:9':
        return 'Best for landscape and YouTube style videos';
      case '9:16':
      default:
        return 'Best for reels, shorts and story format';
    }
  }

  void _goNext() {
    _syncProvider();

    final provider = context.read<EditorProvider>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PreviewScreen(
          imagePaths: provider.photoPaths,
          imageDurations: provider.imageDurations,
          musicPath: provider.musicPath,
          audioTrimStart: provider.audioTrimStart,
          audioTrimEnd: provider.audioTrimEnd,
          transition: provider.transitionType,
          transitionDuration: provider.transitionDuration,
          ratio: provider.aspectRatio,
          resolution: provider.resolution,
          speed: provider.speed,
          overlayText: provider.overlayText,
          textPosition: provider.textPosition,
          textSize: provider.textSize,
          textColor: provider.textColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final provider = context.watch<EditorProvider>();
    final previewImage =
    provider.photoPaths.isNotEmpty ? provider.photoPaths.first : null;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Ratio & Resolution',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: IconThemeData(color: colorScheme.onSurface),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: [
          _buildTopCard(),
          const SizedBox(height: 16),
          _buildPreviewCard(previewImage),
          const SizedBox(height: 16),
          _buildRatioCard(),
          const SizedBox(height: 16),
          _buildResolutionCard(),
          const SizedBox(height: 16),
          _buildFormatInfoCard(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _resetFormat,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(58),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    side: BorderSide(color: colorScheme.outlineVariant),
                    foregroundColor: colorScheme.onSurface,
                  ),
                  child: Text(
                    'Reset',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _goNext,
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
                    'Continue to Preview',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopCard() {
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
            'Choose Output Format',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Select aspect ratio and export resolution for social-media-friendly output before preview and export.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _InfoChip(
                  icon: Icons.crop_rounded,
                  label: selectedRatio,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoChip(
                  icon: Icons.high_quality_rounded,
                  label: selectedResolution,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(String? previewImage) {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Live Canvas Preview',
      subtitle: 'Preview area changes according to selected ratio.',
      child: AspectRatio(
        aspectRatio: _getAspectRatioValue(),
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: previewImage == null
              ? Center(
            child: Text(
              'No preview image available',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.65),
                fontWeight: FontWeight.w600,
              ),
            ),
          )
              : ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image(
                  image: ResizeImage(
                    FileImage(File(previewImage)),
                    width: 1080,
                  ),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) {
                    return Center(
                      child: Icon(
                        Icons.broken_image_rounded,
                        size: 42,
                        color: theme.colorScheme.onSurface
                            .withOpacity(0.45),
                      ),
                    );
                  },
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Canvas: $selectedRatio • Export: $selectedResolution',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRatioCard() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Aspect Ratio',
      subtitle: 'Choose the frame shape for final output.',
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: ratioOptions.map((item) {
          final value = item['value']!;
          final label = item['label']!;
          final desc = item['desc']!;
          final isSelected = selectedRatio == value;

          return GestureDetector(
            onTap: () => _selectRatio(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 156,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF6C63FF).withOpacity(
                  theme.brightness == Brightness.dark ? 0.18 : 0.08,
                )
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF6C63FF)
                      : theme.colorScheme.outlineVariant,
                  width: isSelected ? 1.4 : 1,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF6C63FF)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF6C63FF)
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Icon(
                      Icons.crop_free_rounded,
                      color: isSelected ? Colors.white : const Color(0xFF6C63FF),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    desc,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.2,
                      color: theme.colorScheme.onSurface.withOpacity(0.65),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildResolutionCard() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Export Resolution',
      subtitle: 'Choose output quality for final rendered video.',
      child: Column(
        children: resolutionOptions.map((item) {
          final value = item['value']!;
          final label = item['label']!;
          final desc = item['desc']!;
          final isSelected = selectedResolution == value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => _selectResolution(value),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF6C63FF).withOpacity(
                    theme.brightness == Brightness.dark ? 0.18 : 0.08,
                  )
                      : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF6C63FF)
                        : theme.colorScheme.outlineVariant,
                    width: isSelected ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF6C63FF)
                            : theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF6C63FF)
                              : theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Icon(
                        Icons.high_quality_rounded,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF6C63FF),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            desc,
                            style: TextStyle(
                              fontSize: 12.8,
                              color: theme.colorScheme.onSurface
                                  .withOpacity(0.65),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: isSelected
                          ? const Color(0xFF6C63FF)
                          : theme.colorScheme.onSurface.withOpacity(0.45),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFormatInfoCard() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Format Info',
      subtitle: 'Current output setup summary.',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Text(
          'Selected ratio $selectedRatio with $selectedResolution resolution. ${_getFormatDescription()}. Export logic should use these dimensions while rendering final video.',
          style: TextStyle(
            color: theme.colorScheme.onSurface.withOpacity(0.65),
            height: 1.45,
          ),
        ),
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
        borderRadius: BorderRadius.circular(24),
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
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: theme.colorScheme.onSurface.withOpacity(0.65),
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}