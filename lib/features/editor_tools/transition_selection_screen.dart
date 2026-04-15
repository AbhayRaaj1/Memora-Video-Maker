import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../project_editor/controller/editor_provider.dart';
import 'effects_screen.dart';

class TransitionSelectionScreen extends StatefulWidget {
  const TransitionSelectionScreen({super.key});

  @override
  State<TransitionSelectionScreen> createState() =>
      _TransitionSelectionScreenState();
}

class _TransitionSelectionScreenState extends State<TransitionSelectionScreen> {
  late String selectedTransition;
  late double transitionDuration;

  final List<Map<String, dynamic>> transitions = const [
    {
      'label': 'Fade',
      'value': 'fade',
      'icon': Icons.gradient_rounded,
      'desc': 'Smooth fade between photos',
    },
    {
      'label': 'Slide',
      'value': 'slide',
      'icon': Icons.swipe_rounded,
      'desc': 'Next photo slides into view',
    },
    {
      'label': 'Zoom',
      'value': 'zoom',
      'icon': Icons.zoom_in_rounded,
      'desc': 'Zoom style transition effect',
    },
    {
      'label': 'Dissolve',
      'value': 'dissolve',
      'icon': Icons.blur_on_rounded,
      'desc': 'Soft dissolve blending effect',
    },
    {
      'label': 'Flip',
      'value': 'flip',
      'icon': Icons.flip_rounded,
      'desc': 'Flip animation between images',
    },
    {
      'label': 'Motion',
      'value': 'motion',
      'icon': Icons.motion_photos_on_rounded,
      'desc': 'Basic motion transition feel',
    },
  ];

  @override
  void initState() {
    super.initState();
    final provider = context.read<EditorProvider>();

    selectedTransition = provider.transitionType.trim().isEmpty
        ? 'fade'
        : provider.transitionType;

    transitionDuration =
    provider.transitionDuration > 0 ? provider.transitionDuration : 1.0;
  }

  void _saveTransition() {
    final provider = context.read<EditorProvider>();
    provider.setTransitionType(selectedTransition);
    provider.setTransitionDuration(transitionDuration);
  }

  void _goNext() {
    _saveTransition();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const EffectsScreen(),
      ),
    );
  }

  String _getPreviewText() {
    switch (selectedTransition) {
      case 'fade':
        return 'Photos will blend smoothly with fade effect.';
      case 'slide':
        return 'Next photo will slide into the frame.';
      case 'zoom':
        return 'Photos will transition with zoom feeling.';
      case 'dissolve':
        return 'Photos will softly dissolve into each other.';
      case 'flip':
        return 'Photos will switch with flip animation style.';
      case 'motion':
        return 'Photos will have basic motion-style transition.';
      default:
        return 'Transition preview';
    }
  }

  IconData _getPreviewIcon() {
    final item = transitions.firstWhere(
          (e) => e['value'] == selectedTransition,
      orElse: () => transitions.first,
    );
    return item['icon'] as IconData;
  }

  String _getSelectedTitle() {
    return selectedTransition[0].toUpperCase() +
        selectedTransition.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Transitions',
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
                _buildTopCard(),
                const SizedBox(height: 16),
                _buildPreviewCard(),
                const SizedBox(height: 16),
                _buildTransitionOptions(),
                const SizedBox(height: 16),
                _buildDurationCard(),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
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
          ),
        ],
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
            'Apply Transition Effects',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose how one photo changes into the next photo in your slideshow video.',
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
                  icon: _getPreviewIcon(),
                  label: _getSelectedTitle().toUpperCase(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoChip(
                  icon: Icons.timer_outlined,
                  label: '${transitionDuration.toStringAsFixed(1)} sec',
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
      title: 'Transition Preview',
      subtitle: 'Selected transition summary',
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
              child: Icon(
                _getPreviewIcon(),
                color: const Color(0xFF6C63FF),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getSelectedTitle(),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _getPreviewText(),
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

  Widget _buildTransitionOptions() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Choose Transition',
      subtitle: 'Select one transition for your slideshow',
      child: Column(
        children: transitions.map((item) {
          final value = item['value'] as String;
          final label = item['label'] as String;
          final desc = item['desc'] as String;
          final icon = item['icon'] as IconData;
          final isSelected = selectedTransition == value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () {
                setState(() {
                  selectedTransition = value;
                });
                _saveTransition();
              },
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
                        icon,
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
                              color: theme.colorScheme.onSurface.withOpacity(0.65),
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

  Widget _buildDurationCard() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Transition Duration',
      subtitle: 'Control how long each transition should last',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${transitionDuration.toStringAsFixed(1)} sec',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          Slider(
            value: transitionDuration,
            min: 0.2,
            max: 3.0,
            divisions: 14,
            label: '${transitionDuration.toStringAsFixed(1)} sec',
            onChanged: (value) {
              setState(() {
                transitionDuration = value;
              });
              _saveTransition();
            },
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Text(
              'Recommended: 0.8 sec to 1.2 sec for smooth slideshow transitions.',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.65),
                height: 1.45,
              ),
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