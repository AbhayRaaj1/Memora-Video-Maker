import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../project_editor/controller/editor_provider.dart';
import 'overlay_screen.dart';

class StickersScreen extends StatefulWidget {
  const StickersScreen({super.key});

  @override
  State<StickersScreen> createState() => _StickersScreenState();
}

class _StickersScreenState extends State<StickersScreen> {
  String? selectedSticker;
  double stickerScale = 1.0;
  double stickerRotation = 0.0;
  Offset stickerOffset = Offset.zero;

  final List<String> assetStickers = const [
    'assets/stickers/celebration.png',
    'assets/stickers/stay-home.png',
    'assets/stickers/emoticon.png',
    'assets/stickers/alphabetical.png',
    'assets/stickers/balloon.png',
    'assets/stickers/christmas.png',
    'assets/stickers/flamingo.png',
    'assets/stickers/oops.png',
    'assets/stickers/office.png',
    'assets/stickers/facebook.png',
    'assets/stickers/well-done.png',
    'assets/stickers/creativity.png',
    'assets/stickers/merry-christmas.png',
    'assets/stickers/happy-birthday.png',
    'assets/stickers/global.png',
    'assets/stickers/encouraging.png',
    'assets/stickers/happy-anniversary.png',
    'assets/stickers/i-am-proud-of-you.png',
    'assets/stickers/congrats.png',
    'assets/stickers/target.png',
    'assets/stickers/relax.png',
    'assets/stickers/flowers.png',
    'assets/stickers/full-stack.png',
    'assets/stickers/wip.png',
    'assets/stickers/coin.png',
    'assets/stickers/new-post.png',
    'assets/stickers/ice-cream.png',
    'assets/stickers/thank-you.png',
    'assets/stickers/balloons.png',
    'assets/stickers/coding.png',
    'assets/stickers/rain.png',
    'assets/stickers/courier.png',
    'assets/stickers/cupcake.png',
    'assets/stickers/i-love-you.png',
    'assets/stickers/party-hat.png',
    'assets/stickers/domain.png',
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<EditorProvider>();
      final filters = provider.filterSettings;

      setState(() {
        selectedSticker = provider.selectedSticker;
        stickerScale = provider.stickerLiveScale > 0
            ? provider.stickerLiveScale
            : provider.stickerScale;
        stickerOffset = provider.stickerOffset;
        stickerRotation =
            (filters['stickerRotation'] as num?)?.toDouble() ?? 0.0;
      });
    });
  }

  void _syncProvider() {
    final provider = context.read<EditorProvider>();

    provider.setSelectedSticker(selectedSticker);
    provider.setStickerScale(stickerScale);
    provider.setStickerLiveScale(stickerScale);
    provider.setStickerOffset(stickerOffset);

    provider.setFilterSettings({
      ...provider.filterSettings,
      'selectedSticker': selectedSticker,
      'stickerScale': stickerScale,
      'stickerLiveScale': stickerScale,
      'stickerOffsetX': stickerOffset.dx,
      'stickerOffsetY': stickerOffset.dy,
      'stickerRotation': stickerRotation,
    });
  }

  void _selectSticker(String value) {
    setState(() {
      selectedSticker = value;
      stickerScale = 1.0;
      stickerRotation = 0.0;
      stickerOffset = Offset.zero;
    });
    _syncProvider();
  }

  void _removeSticker() {
    setState(() {
      selectedSticker = null;
      stickerScale = 1.0;
      stickerRotation = 0.0;
      stickerOffset = Offset.zero;
    });
    _syncProvider();
  }

  void _resetTransform() {
    if (selectedSticker == null) return;

    setState(() {
      stickerScale = 1.0;
      stickerRotation = 0.0;
      stickerOffset = Offset.zero;
    });
    _syncProvider();
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (selectedSticker == null) return;

    setState(() {
      stickerOffset += details.focalPointDelta;
      stickerScale = (stickerScale * details.scale).clamp(0.5, 3.0);
      stickerRotation += details.rotation;
    });
    _syncProvider();
  }

  void _goNext() {
    _syncProvider();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OverlayScreen(),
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
          'Stickers & Emoji',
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
          _buildTransformCard(),
          const SizedBox(height: 16),
          _buildAssetStickerPanel(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _removeSticker,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(58),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    side: BorderSide(color: colorScheme.outlineVariant),
                    foregroundColor: colorScheme.onSurface,
                  ),
                  child: Text(
                    'Remove',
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
            'Decorate with Stickers',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add static stickers or emoji overlays, then drag, resize and rotate them on the preview canvas.',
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
                  icon: Icons.emoji_emotions_rounded,
                  label:
                  selectedSticker == null ? 'NO STICKER' : 'STICKER ADDED',
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: _InfoChip(
                  icon: Icons.open_with_rounded,
                  label: 'DRAG / SCALE / ROTATE',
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
      title: 'Sticker Preview',
      subtitle: 'Touch and move the sticker directly on the image preview.',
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
                    Image.file(
                      File(previewImage),
                      fit: BoxFit.cover,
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
                    if (selectedSticker != null)
                      Center(
                        child: Transform.translate(
                          offset: stickerOffset,
                          child: GestureDetector(
                            onScaleUpdate: _onScaleUpdate,
                            child: Transform.rotate(
                              angle: stickerRotation,
                              child: Transform.scale(
                                scale: stickerScale,
                                child: _StickerPreviewItem(
                                  value: selectedSticker!,
                                ),
                              ),
                            ),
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
                          selectedSticker == null
                              ? 'Select a sticker or emoji from below.'
                              : 'Scale: ${stickerScale.toStringAsFixed(2)} • Rotation: ${stickerRotation.toStringAsFixed(2)}',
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

  Widget _buildTransformCard() {
    return _SectionCard(
      title: 'Transform Controls',
      subtitle: 'Adjust sticker size and rotation manually for better control.',
      child: Column(
        children: [
          _AdjustmentSlider(
            title: 'Scale',
            valueLabel: stickerScale.toStringAsFixed(2),
            value: stickerScale,
            min: 0.5,
            max: 3.0,
            divisions: 25,
            icon: Icons.zoom_out_map_rounded,
            onChanged: selectedSticker == null
                ? null
                : (value) {
              setState(() {
                stickerScale = value;
              });
              _syncProvider();
            },
          ),
          const SizedBox(height: 12),
          _AdjustmentSlider(
            title: 'Rotation',
            valueLabel: stickerRotation.toStringAsFixed(2),
            value: stickerRotation,
            min: -math.pi,
            max: math.pi,
            divisions: 24,
            icon: Icons.rotate_right_rounded,
            onChanged: selectedSticker == null
                ? null
                : (value) {
              setState(() {
                stickerRotation = value;
              });
              _syncProvider();
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: selectedSticker == null ? null : _resetTransform,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                foregroundColor: Theme.of(context).colorScheme.onSurface,
              ),
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text(
                'Reset Transform',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssetStickerPanel() {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Static Stickers',
      subtitle: 'Select a sticker asset from your app bundle.',
      child: SizedBox(
        height: 152,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: assetStickers.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, index) {
            final value = assetStickers[index];
            final isSelected = selectedSticker == value;

            return GestureDetector(
              onTap: () => _selectSticker(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 118,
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
                            errorBuilder: (_, __, ___) {
                              return const Icon(
                                Icons.image_not_supported_rounded,
                                color: Color(0xFF6C63FF),
                                size: 34,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      value.split('/').last.replaceAll('.png', ''),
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
}

class _StickerPreviewItem extends StatelessWidget {
  final String value;

  const _StickerPreviewItem({
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (value.startsWith('emoji:')) {
      return Text(
        value.replaceFirst('emoji:', ''),
        style: const TextStyle(fontSize: 72),
      );
    }

    return Image.asset(
      value,
      width: 100,
      height: 100,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) {
        return Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? const Color(0xFF6C63FF).withOpacity(0.16)
                : const Color(0xFFEDE9FE),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.image_not_supported_rounded,
            color: Color(0xFF6C63FF),
            size: 34,
          ),
        );
      },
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
  final ValueChanged<double>? onChanged;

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