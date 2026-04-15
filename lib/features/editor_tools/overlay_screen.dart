import 'dart:io';

import 'package:flutter/material.dart';
import 'package:memora_video_maker/features/editor_tools/speed_control_screen.dart';
import 'package:provider/provider.dart';

import '../project_editor/controller/editor_provider.dart';

class OverlayScreen extends StatefulWidget {
  const OverlayScreen({super.key});

  @override
  State<OverlayScreen> createState() => _OverlayScreenState();
}

class _OverlayScreenState extends State<OverlayScreen> {
  String selectedCategory = 'frames';
  String? selectedFrame;
  String? selectedLightLeak;
  String? selectedThemeOverlay;
  String? selectedPattern;

  // default auto selected = fill
  String overlayFitMode = 'fill';

  final Map<String, List<String>> overlayAssets = const {
    'frames': [
      'assets/overlays/frames/frame1.png',
      'assets/overlays/frames/frame4.png',
      'assets/overlays/frames/frame3.png',
      'assets/overlays/frames/frame5.png',
      'assets/overlays/frames/frame6.png',
    ],
    'lightLeaks': [
      'assets/overlays/light_leaks/leak1.png',
      'assets/overlays/light_leaks/leak2.png',
      'assets/overlays/light_leaks/leak3.png',
    ],
    'festival': [
      'assets/overlays/festival/festival1.png',
      'assets/overlays/festival/festival2.png',
      'assets/overlays/festival/festival4.png',
      'assets/overlays/festival/festival5.png',
    ],
  };

  final List<String> backgroundPatterns = const [
    'assets/overlays/patterns/pattern1.png',
    'assets/overlays/patterns/pattern2.png',
    'assets/overlays/patterns/pattern3.png',
    'assets/overlays/patterns/pattern4.png',
    'assets/overlays/patterns/pattern5.png',
    'assets/overlays/patterns/pattern6.png',
    'assets/overlays/patterns/pattern7.png',
  ];

  String? get _currentSelectedOverlay {
    switch (selectedCategory) {
      case 'frames':
        return selectedFrame;
      case 'lightLeaks':
        return selectedLightLeak;
      case 'festival':
        return selectedThemeOverlay;
      default:
        return null;
    }
  }

  bool get hasAnyOverlay =>
      selectedFrame != null ||
          selectedLightLeak != null ||
          selectedThemeOverlay != null ||
          selectedPattern != null;

  Widget _buildOverlayImage(String path, {BoxFit fit = BoxFit.cover}) {
    return Image.asset(
      path,
      fit: fit,
      filterQuality: FilterQuality.low,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<EditorProvider>();
      final filters = provider.filterSettings;

      setState(() {
        selectedCategory =
            (filters['overlayCategory'] as String?) ?? 'frames';
        selectedFrame = filters['selectedFrame'] as String?;
        selectedLightLeak = filters['selectedLightLeak'] as String?;
        selectedThemeOverlay = filters['selectedThemeOverlay'] as String?;
        selectedPattern = filters['selectedPattern'] as String?;
        overlayFitMode = (filters['overlayFitMode'] as String?) ?? 'fill';
      });
    });
  }

  void _syncProvider() {
    final provider = context.read<EditorProvider>();

    provider.setFilterSettings({
      ...provider.filterSettings,
      'overlayCategory': selectedCategory,
      'selectedFrame': selectedFrame,
      'selectedLightLeak': selectedLightLeak,
      'selectedThemeOverlay': selectedThemeOverlay,
      'selectedPattern': selectedPattern,
      'overlayFitMode': overlayFitMode,
    });
  }

  void _selectCategory(String value) {
    setState(() {
      selectedCategory = value;

      // reset others
      selectedFrame = null;
      selectedLightLeak = null;
      selectedThemeOverlay = null;

      if (value == 'festival') {
        selectedThemeOverlay = overlayAssets['festival']!.first;
      } else if (value == 'frames') {
        selectedFrame = overlayAssets['frames']!.first;
      } else if (value == 'lightLeaks') {
        selectedLightLeak = overlayAssets['lightLeaks']!.first;
      }
    });

    _syncProvider();
  }

  void _selectOverlay(String value) {
    setState(() {
      if (selectedCategory == 'frames') {
        selectedFrame = value;
      } else if (selectedCategory == 'lightLeaks') {
        selectedLightLeak = value;
      } else if (selectedCategory == 'festival') {
        selectedThemeOverlay = value;
      }
    });
    _syncProvider();
  }

  void _selectPattern(String value) {
    setState(() {
      selectedPattern = value;
    });
    _syncProvider();
  }

  void _clearOverlay() {
    setState(() {
      selectedFrame = null;
      selectedLightLeak = null;
      selectedThemeOverlay = null;
      selectedPattern = null;
      selectedCategory = 'frames';
      overlayFitMode = 'fill';
    });
    _syncProvider();
  }

  void _goNext() {
    _syncProvider();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SpeedControlScreen(),
      ),
    );
  }

  String _prettyName(String path) {
    return path
        .split('/')
        .last
        .replaceAll('.png', '')
        .replaceAll('-', ' ')
        .replaceAll('_', ' ');
  }

  Widget _buildFastPreviewImage(
      String previewImage, {
        BoxFit fit = BoxFit.contain,
      }) {
    return Image(
      image: ResizeImage(
        FileImage(File(previewImage)),
        width: 1080,
      ),
      fit: fit,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) {
        return Center(
          child: Icon(
            Icons.broken_image_rounded,
            size: 42,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.45),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final provider = context.watch<EditorProvider>();
    final previewImage =
    provider.photoPaths.isNotEmpty ? provider.photoPaths.first : null;

    final currentList = overlayAssets[selectedCategory] ?? const <String>[];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Overlays & Frames',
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
          _buildCategoryCard(),
          const SizedBox(height: 16),
          _buildOverlayPanel(currentList),
          const SizedBox(height: 16),
          _buildPatternPanel(),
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
                  onPressed: _clearOverlay,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(58),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    side: BorderSide(color: colorScheme.outlineVariant),
                    foregroundColor: colorScheme.onSurface,
                  ),
                  child: Text(
                    'Clear',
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
            'Enhance Visual Presentation',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Apply decorative frames, light leaks, festive overlays, and background patterns before exporting.',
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
                  icon: Icons.layers_rounded,
                  label: selectedCategory.toUpperCase(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoChip(
                  icon: Icons.fit_screen_rounded,
                  label: overlayFitMode == 'fit' ? 'FIT MODE' : 'FILL MODE',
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
      title: 'Overlay Preview',
      subtitle:
      'Preview selected frame, light leak, festive overlay, and background pattern together.',
      child: AspectRatio(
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
                if (selectedPattern != null)
                  _buildOverlayImage(
                    selectedPattern!,
                    fit: overlayFitMode == 'fill'
                        ? BoxFit.cover
                        : BoxFit.contain,
                  ),

                _buildFastPreviewImage(
                  previewImage,
                  fit: overlayFitMode == 'fill'
                      ? BoxFit.cover
                      : BoxFit.contain,
                ),

                if (selectedLightLeak != null)
                  Opacity(
                    opacity: 0.60,
                    child: _buildOverlayImage(
                      selectedLightLeak!,
                      fit: overlayFitMode == 'fill'
                          ? BoxFit.cover
                          : BoxFit.contain,
                    ),
                  ),

                if (selectedThemeOverlay != null)
                  _buildOverlayImage(
                    selectedThemeOverlay!,
                    fit: overlayFitMode == 'fill'
                        ? BoxFit.cover
                        : BoxFit.contain,
                  ),

                if (selectedFrame != null)
                  _buildOverlayImage(
                    selectedFrame!,
                    fit: overlayFitMode == 'fill'
                        ? BoxFit.cover
                        : BoxFit.contain,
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
                      !hasAnyOverlay
                          ? 'Select overlay or pattern from below.'
                          : 'Frame: ${selectedFrame == null ? "None" : _prettyName(selectedFrame!)} • Leak: ${selectedLightLeak == null ? "None" : _prettyName(selectedLightLeak!)} • Festival: ${selectedThemeOverlay == null ? "None" : _prettyName(selectedThemeOverlay!)} • Pattern: ${selectedPattern == null ? "None" : _prettyName(selectedPattern!)}',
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

  Widget _buildCategoryCard() {
    final theme = Theme.of(context);

    final categories = const [
      {'label': 'Frames', 'value': 'frames', 'icon': Icons.crop_rounded},
      {
        'label': 'Light Leaks',
        'value': 'lightLeaks',
        'icon': Icons.wb_iridescent_rounded,
      },
      {
        'label': 'Festival',
        'value': 'festival',
        'icon': Icons.celebration_rounded,
      },
    ];

    return _SectionCard(
      title: 'Overlay Categories',
      subtitle: 'Choose the type of visual layer you want to apply.',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: categories.map((item) {
          final value = item['value'] as String;
          final label = item['label'] as String;
          final icon = item['icon'] as IconData;
          final isSelected = selectedCategory == value;

          return GestureDetector(
            onTap: () => _selectCategory(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF6C63FF).withOpacity(
                  theme.brightness == Brightness.dark ? 0.18 : 0.08,
                )
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF6C63FF)
                      : theme.colorScheme.outlineVariant,
                  width: isSelected ? 1.4 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: isSelected
                        ? const Color(0xFF6C63FF)
                        : theme.colorScheme.onSurface.withOpacity(0.65),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? const Color(0xFF6C63FF)
                          : theme.colorScheme.onSurface,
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

  Widget _buildOverlayPanel(List<String> items) {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Overlay Selector',
      subtitle: 'Pick an item from the selected category.',
      child: SizedBox(
        height: 152,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, index) {
            final value = items[index];
            final isSelected = _currentSelectedOverlay == value;

            return GestureDetector(
              onTap: () => _selectOverlay(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 124,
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
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: theme.brightness == Brightness.dark
                              ? const Color(0xFF6C63FF).withOpacity(0.16)
                              : const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            value,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.low,
                            errorBuilder: (_, __, ___) {
                              return const Center(
                                child: Icon(
                                  Icons.image_not_supported_rounded,
                                  color: Color(0xFF6C63FF),
                                  size: 30,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _prettyName(value),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.8,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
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

  Widget _buildPatternPanel() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Background Patterns',
      subtitle: 'Useful for portrait images and decorative backgrounds.',
      child: SizedBox(
        height: 152,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: backgroundPatterns.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, index) {
            final value = backgroundPatterns[index];
            final isSelected = selectedPattern == value;

            return GestureDetector(
              onTap: () => _selectPattern(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 124,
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
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: theme.brightness == Brightness.dark
                              ? const Color(0xFF6C63FF).withOpacity(0.16)
                              : const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            value,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.low,
                            errorBuilder: (_, __, ___) {
                              return const Center(
                                child: Icon(
                                  Icons.grid_view_rounded,
                                  color: Color(0xFF6C63FF),
                                  size: 30,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _prettyName(value),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.8,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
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

  Widget _buildFitModeCard() {
    return _SectionCard(
      title: 'Fit / Fill Scaling',
      subtitle:
      'Choose how overlays and patterns should scale on the preview canvas.',
      child: Row(
        children: [
          Expanded(
            child: _ModeButton(
              title: 'Fit',
              subtitle: 'Keep full asset visible',
              icon: Icons.fit_screen_rounded,
              isSelected: overlayFitMode == 'fit',
              onTap: () {
                setState(() {
                  overlayFitMode = 'fit';
                });
                _syncProvider();
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ModeButton(
              title: 'Fill',
              subtitle: 'Cover the full frame',
              icon: Icons.crop_free_rounded,
              isSelected: overlayFitMode == 'fill',
              onTap: () {
                setState(() {
                  overlayFitMode = 'fill';
                });
                _syncProvider();
              },
            ),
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