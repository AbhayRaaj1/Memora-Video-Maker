import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:memora_video_maker/features/editor_tools/stickers_screen.dart';
import 'package:provider/provider.dart';

import '../project_editor/controller/editor_provider.dart';

class EffectsScreen extends StatefulWidget {
  const EffectsScreen({super.key});

  @override
  State<EffectsScreen> createState() => _EffectsScreenState();
}

class _EffectsScreenState extends State<EffectsScreen> {
  double brightness = 0.0;
  double contrast = 1.0;
  double saturation = 1.0;
  double blur = 0.0;

  String selectedPreset = 'custom';
  String fitMode = 'fit';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<EditorProvider>();
      final filters = provider.filterSettings;

      setState(() {
        brightness = provider.brightness;
        contrast = provider.contrast;
        saturation = provider.saturation;
        blur = (filters['blur'] as num?)?.toDouble() ?? 0.0;
        selectedPreset = (filters['preset'] as String?) ?? 'custom';
        fitMode = (filters['fitMode'] as String?) ?? 'fit';
      });
    });
  }

  void _syncProvider() {
    final provider = context.read<EditorProvider>();

    provider.setBrightness(brightness);
    provider.setContrast(contrast);
    provider.setSaturation(saturation);

    provider.setFilterSettings({
      ...provider.filterSettings,
      'brightness': brightness,
      'contrast': contrast,
      'saturation': saturation,
      'blur': blur,
      'preset': selectedPreset,
      'fitMode': fitMode,
    });
  }

  void _applyPreset(String preset) {
    setState(() {
      selectedPreset = preset;

      switch (preset) {
        case 'vintage':
          brightness = 0.05;
          contrast = 1.10;
          saturation = 0.80;
          blur = 0.20;
          break;
        case 'cool':
          brightness = -0.02;
          contrast = 1.05;
          saturation = 0.90;
          blur = 0.0;
          break;
        case 'warm':
          brightness = 0.06;
          contrast = 1.08;
          saturation = 1.18;
          blur = 0.0;
          break;
        default:
          brightness = 0.0;
          contrast = 1.0;
          saturation = 1.0;
          blur = 0.0;
      }
    });

    _syncProvider();
  }

  void _resetEffects() {
    setState(() {
      brightness = 0.0;
      contrast = 1.0;
      saturation = 1.0;
      blur = 0.0;
      selectedPreset = 'custom';
      fitMode = 'fit';
    });

    _syncProvider();
  }

  void _goNext() {
    _syncProvider();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const StickersScreen(),
      ),
    );
  }

  String _getPresetSubtitle(String preset) {
    switch (preset) {
      case 'vintage':
        return 'Soft old-film look';
      case 'cool':
        return 'Clean bluish tone';
      case 'warm':
        return 'Golden cozy feel';
      default:
        return 'Manual control setup';
    }
  }

  ColorFilter _buildPreviewFilter() {
    final matrix = <double>[
      contrast * saturation, 0, 0, 0, brightness * 255,
      0, contrast, 0, 0, brightness * 255,
      0, 0, contrast * saturation, 0, brightness * 255,
      0, 0, 0, 1, 0,
    ];

    return ColorFilter.matrix(matrix);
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
          'Effects & Filters',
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
          _buildPresetCard(previewImage),
          const SizedBox(height: 16),
          _buildAdjustmentCard(),
          const SizedBox(height: 16),
          _buildFitModeCard(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _resetEffects,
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
                    'Next',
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
            'Improve Photo Appearance',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Apply brightness, contrast, saturation, blur and filter presets before exporting your slideshow.',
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
                  icon: Icons.tune_rounded,
                  label: selectedPreset.toUpperCase(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoChip(
                  icon: Icons.crop_free_rounded,
                  label: fitMode == 'fit' ? 'FIT MODE' : 'CROP MODE',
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
      title: 'Live Preview',
      subtitle: 'See how the selected effects will affect your image look.',
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 9 / 16,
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
                    ImageFiltered(
                      imageFilter: ImageFilter.blur(
                        sigmaX: blur * 4,
                        sigmaY: blur * 4,
                      ),
                      child: ColorFiltered(
                        colorFilter: _buildPreviewFilter(),
                        child: Image.file(
                          File(previewImage),
                          fit: fitMode == 'crop'
                              ? BoxFit.cover
                              : BoxFit.contain,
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
                      ),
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
                          'Preset: ${selectedPreset[0].toUpperCase()}${selectedPreset.substring(1)} • Blur: ${blur.toStringAsFixed(1)}',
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
        ],
      ),
    );
  }

  Widget _buildPresetCard(String? previewImage) {
    final theme = Theme.of(context);

    final presets = [
      {
        'label': 'Custom',
        'value': 'custom',
        'icon': Icons.tune_rounded,
      },
      {
        'label': 'Vintage',
        'value': 'vintage',
        'icon': Icons.photo_filter_rounded,
      },
      {
        'label': 'Cool',
        'value': 'cool',
        'icon': Icons.ac_unit_rounded,
      },
      {
        'label': 'Warm',
        'value': 'warm',
        'icon': Icons.wb_sunny_rounded,
      },
    ];

    return _SectionCard(
      title: 'Filter Presets',
      subtitle: 'Tap any preset card to instantly apply a filter style.',
      child: SizedBox(
        height: 168,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: presets.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, index) {
            final item = presets[index];
            final value = item['value'] as String;
            final label = item['label'] as String;
            final icon = item['icon'] as IconData;
            final isSelected = selectedPreset == value;

            return GestureDetector(
              onTap: () => _applyPreset(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 128,
                padding: const EdgeInsets.all(12),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: theme.brightness == Brightness.dark
                              ? const Color(0xFF6C63FF).withOpacity(0.16)
                              : const Color(0xFFEDE9FE),
                        ),
                        child: previewImage == null
                            ? Icon(
                          icon,
                          size: 34,
                          color: const Color(0xFF6C63FF),
                        )
                            : ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(
                            File(previewImage),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return Icon(
                                icon,
                                size: 34,
                                color: const Color(0xFF6C63FF),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getPresetSubtitle(value),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.8,
                        color: theme.colorScheme.onSurface.withOpacity(0.65),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAdjustmentCard() {
    return _SectionCard(
      title: 'Basic Adjustments',
      subtitle: 'Fine tune appearance using sliders.',
      child: Column(
        children: [
          _AdjustmentSlider(
            title: 'Brightness',
            valueLabel: brightness.toStringAsFixed(2),
            value: brightness,
            min: -1.0,
            max: 1.0,
            divisions: 20,
            icon: Icons.brightness_6_rounded,
            onChanged: (value) {
              setState(() {
                brightness = value;
                selectedPreset = 'custom';
              });
              _syncProvider();
            },
          ),
          const SizedBox(height: 12),
          _AdjustmentSlider(
            title: 'Contrast',
            valueLabel: contrast.toStringAsFixed(2),
            value: contrast,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            icon: Icons.contrast_rounded,
            onChanged: (value) {
              setState(() {
                contrast = value;
                selectedPreset = 'custom';
              });
              _syncProvider();
            },
          ),
          const SizedBox(height: 12),
          _AdjustmentSlider(
            title: 'Saturation',
            valueLabel: saturation.toStringAsFixed(2),
            value: saturation,
            min: 0.0,
            max: 2.0,
            divisions: 20,
            icon: Icons.palette_rounded,
            onChanged: (value) {
              setState(() {
                saturation = value;
                selectedPreset = 'custom';
              });
              _syncProvider();
            },
          ),
          const SizedBox(height: 12),
          _AdjustmentSlider(
            title: 'Blur',
            valueLabel: blur.toStringAsFixed(1),
            value: blur,
            min: 0.0,
            max: 2.0,
            divisions: 20,
            icon: Icons.blur_on_rounded,
            onChanged: (value) {
              setState(() {
                blur = value;
                selectedPreset = 'custom';
              });
              _syncProvider();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFitModeCard() {
    return _SectionCard(
      title: 'Crop / Fit Adjustment',
      subtitle: 'Choose how the image should be displayed on the preview canvas.',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ModeButton(
                  title: 'Fit',
                  subtitle: 'Show full image',
                  icon: Icons.fit_screen_rounded,
                  isSelected: fitMode == 'fit',
                  onTap: () {
                    setState(() {
                      fitMode = 'fit';
                    });
                    _syncProvider();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ModeButton(
                  title: 'Crop',
                  subtitle: 'Fill full frame',
                  icon: Icons.crop_rounded,
                  isSelected: fitMode == 'crop',
                  onTap: () {
                    setState(() {
                      fitMode = 'crop';
                    });
                    _syncProvider();
                  },
                ),
              ),
            ],
          ),
        ],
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

class _AdjustmentSlider extends StatelessWidget {
  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final IconData icon;
  final ValueChanged<double> onChanged;

  const _AdjustmentSlider({
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF6C63FF)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              Text(
                valueLabel,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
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
                icon,
                color: isSelected ? Colors.white : const Color(0xFF6C63FF),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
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
  }
}