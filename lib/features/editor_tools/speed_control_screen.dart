import 'package:flutter/material.dart';
import 'package:memora_video_maker/features/editor_tools/ratio_resolution_screen.dart';
import 'package:provider/provider.dart';

import '../project_editor/controller/editor_provider.dart';

class SpeedControlScreen extends StatefulWidget {
  const SpeedControlScreen({super.key});

  @override
  State<SpeedControlScreen> createState() => _SpeedControlScreenState();
}

class _SpeedControlScreenState extends State<SpeedControlScreen> {
  double selectedSpeed = 1.0;

  final List<double> presetSpeeds = const [
    0.5,
    1.0,
    1.5,
    2.0,
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<EditorProvider>();

      setState(() {
        selectedSpeed = provider.speed <= 0 ? 1.0 : provider.speed;
      });
    });
  }

  void _syncProvider() {
    context.read<EditorProvider>().setSpeed(selectedSpeed);
  }

  void _selectSpeed(double value) {
    setState(() {
      selectedSpeed = value;
    });
    _syncProvider();
  }

  void _resetSpeed() {
    setState(() {
      selectedSpeed = 1.0;
    });
    _syncProvider();
  }

  String _getSpeedDescription() {
    if (selectedSpeed < 1.0) {
      return 'Slow motion style output';
    } else if (selectedSpeed == 1.0) {
      return 'Normal playback speed';
    } else if (selectedSpeed > 1.0 && selectedSpeed < 2.0) {
      return 'Slightly faster playback';
    } else {
      return 'Fast output speed';
    }
  }

  void _goNext() {
    _syncProvider();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RatioResolutionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final provider = context.watch<EditorProvider>();
    final totalImages = provider.photoPaths.length;
    final hasMusic = provider.musicPath != null && provider.musicPath!.isNotEmpty;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Video Speed',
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
          _buildTopCard(hasMusic, totalImages),
          const SizedBox(height: 16),
          _buildPreviewCard(),
          const SizedBox(height: 16),
          _buildPresetCard(),
          const SizedBox(height: 16),
          _buildSliderCard(),
          const SizedBox(height: 16),
          _buildAudioNoteCard(hasMusic),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _resetSpeed,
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

  Widget _buildTopCard(bool hasMusic, int totalImages) {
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
            'Control Final Video Speed',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose slow, normal, or fast playback speed for the exported slideshow video.',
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
                  icon: Icons.speed_rounded,
                  label: '${selectedSpeed.toStringAsFixed(1)}x SPEED',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoChip(
                  icon: hasMusic
                      ? Icons.music_note_rounded
                      : Icons.photo_library_rounded,
                  label: hasMusic ? 'AUDIO SYNC NEEDED' : '$totalImages PHOTOS',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Speed Preview',
      subtitle: 'Current selected speed summary',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFF6C63FF).withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.slow_motion_video_rounded,
                color: Color(0xFF6C63FF),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${selectedSpeed.toStringAsFixed(1)}x Speed',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _getSpeedDescription(),
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.65),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetCard() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Quick Speed Options',
      subtitle: 'Choose from common playback speed presets.',
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: presetSpeeds.map((speed) {
          final isSelected = selectedSpeed == speed;

          return GestureDetector(
            onTap: () => _selectSpeed(speed),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 145,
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
                      speed < 1.0
                          ? Icons.slow_motion_video_rounded
                          : speed == 1.0
                          ? Icons.play_circle_fill_rounded
                          : Icons.fast_forward_rounded,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF6C63FF),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${speed.toStringAsFixed(1)}x',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    speed < 1.0
                        ? 'Slow Motion'
                        : speed == 1.0
                        ? 'Normal'
                        : speed == 1.5
                        ? 'Fast'
                        : 'Very Fast',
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

  Widget _buildSliderCard() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Adjust with Slider',
      subtitle: 'Use slider for exact speed control.',
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.tune_rounded,
                  color: Color(0xFF6C63FF),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Selected Speed',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Text(
                  '${selectedSpeed.toStringAsFixed(1)}x',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface.withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ),
          Slider(
            value: selectedSpeed,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            label: '${selectedSpeed.toStringAsFixed(1)}x',
            onChanged: (value) {
              setState(() {
                selectedSpeed = value;
              });
              _syncProvider();
            },
          ),
          Row(
            children: [
              Text(
                '0.5x',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
              const Spacer(),
              Text(
                '2.0x',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAudioNoteCard(bool hasMusic) {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Audio Sync Note',
      subtitle: 'Important behavior for export logic.',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Text(
          hasMusic
              ? 'When export logic is applied, audio duration and playback should be adjusted according to selected speed to keep video and music in sync.'
              : 'No background music selected. Video speed will only affect slideshow playback duration during export.',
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