import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../editor_tools/transition_selection_screen.dart';
import '../project_editor/controller/editor_provider.dart';

class MusicSelectionScreen extends StatefulWidget {
  const MusicSelectionScreen({super.key});

  @override
  State<MusicSelectionScreen> createState() => _MusicSelectionScreenState();
}

class _MusicSelectionScreenState extends State<MusicSelectionScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool isLoading = false;
  bool isPlaying = false;
  bool isProcessing = false;

  String? selectedAudioPath;
  double audioDuration = 0.0;
  double trimStart = 0.0;
  double trimEnd = 0.0;
  double currentPosition = 0.0;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration?>? _durationSub;

  @override
  void initState() {
    super.initState();
    _listenAudioState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadExistingAudio();
    });
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _playerStateSub?.cancel();
    _durationSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _listenAudioState() {
    _positionSub = _audioPlayer.positionStream.listen((position) {
      if (!mounted) return;

      setState(() {
        currentPosition = position.inMilliseconds / 1000;
      });

      if (trimEnd > 0 && currentPosition >= trimEnd && isPlaying) {
        _audioPlayer.pause();
        _audioPlayer.seek(
          Duration(milliseconds: (trimStart * 1000).round()),
        );
      }
    });

    _playerStateSub = _audioPlayer.playerStateStream.listen((state) {
      if (!mounted) return;

      setState(() {
        isPlaying = state.playing;
      });

      if (state.processingState == ProcessingState.completed) {
        _audioPlayer.seek(
          Duration(milliseconds: (trimStart * 1000).round()),
        );
        _audioPlayer.pause();
      }
    });

    _durationSub = _audioPlayer.durationStream.listen((duration) {
      if (!mounted || duration == null) return;

      final total = duration.inMilliseconds / 1000;
      setState(() {
        audioDuration = total;
        if (trimEnd <= 0 || trimEnd > total) {
          trimEnd = total;
        }
      });
    });
  }

  double _getVideoTotalDuration(EditorProvider provider) {
    final imageTotal = provider.imageDurations.isNotEmpty
        ? provider.imageDurations.fold<double>(0, (sum, item) => sum + item)
        : (provider.photoPaths.length * provider.defaultImageDuration);

    final transitionCount = provider.photoPaths.length > 1
        ? provider.photoPaths.length - 1
        : 0;

    final transitionTotal = transitionCount * provider.transitionDuration;
    final rawTotal = imageTotal + transitionTotal;
    final speed = provider.speed <= 0 ? 1.0 : provider.speed;

    return rawTotal / speed;
  }

  Future<void> _loadExistingAudio() async {
    final provider = context.read<EditorProvider>();
    final existingPath = provider.musicPath;

    if (existingPath == null || existingPath.trim().isEmpty) return;

    final file = File(existingPath);
    if (!file.existsSync()) {
      provider.removeMusic();
      return;
    }

    try {
      await _audioPlayer.setFilePath(existingPath);

      final duration = _audioPlayer.duration ?? Duration.zero;
      final totalSeconds = duration.inMilliseconds / 1000;
      final videoDuration = _getVideoTotalDuration(provider);

      final savedTrimStart = provider.audioTrimStart;
      final savedTrimEnd = provider.audioTrimEnd;

      final resolvedTrimStart = savedTrimStart.clamp(0.0, totalSeconds);
      final resolvedTrimEnd = savedTrimEnd > 0
          ? savedTrimEnd.clamp(
        resolvedTrimStart + 0.1 > totalSeconds
            ? totalSeconds
            : resolvedTrimStart + 0.1,
        totalSeconds,
      )
          : (totalSeconds > videoDuration && videoDuration > 0
          ? videoDuration
          : totalSeconds);

      if (!mounted) return;

      setState(() {
        selectedAudioPath = existingPath;
        audioDuration = totalSeconds;
        trimStart = resolvedTrimStart;
        trimEnd = resolvedTrimEnd;
        currentPosition = resolvedTrimStart;
      });

      await _audioPlayer.seek(
        Duration(milliseconds: (trimStart * 1000).round()),
      );
    } catch (_) {
      provider.removeMusic();
    }
  }

  Future<String> copyAudioToAppStorage(String sourcePath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory('${appDir.path}/audio');

    if (!audioDir.existsSync()) {
      await audioDir.create(recursive: true);
    }

    final extension = p.extension(sourcePath);
    final fileName = 'audio_${DateTime.now().millisecondsSinceEpoch}$extension';

    final savedFile = File('${audioDir.path}/$fileName');
    await File(sourcePath).copy(savedFile.path);

    return savedFile.path;
  }

  Future<bool> _requestAudioPermission() async {
    PermissionStatus status;

    if (Platform.isAndroid) {
      status = await Permission.audio.request();
      if (status.isGranted) return true;

      status = await Permission.storage.request();
      if (status.isGranted) return true;
    } else {
      status = await Permission.mediaLibrary.request();
      if (status.isGranted || status.isLimited) return true;
    }

    if (status.isPermanentlyDenied) {
      _showPermissionDialog(
        title: 'Audio Permission Needed',
        message:
        'Music access is required to select audio from your device. Please allow permission from app settings.',
      );
    } else {
      _showMessage('Audio permission denied');
    }

    return false;
  }

  void _showPermissionDialog({
    required String title,
    required String message,
  }) {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  Future<void> pickAudio() async {
    final hasPermission = await _requestAudioPermission();
    if (!hasPermission) return;

    setState(() {
      isLoading = true;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
      );

      if (result == null || result.files.isEmpty) {
        if (!mounted) return;
        setState(() {
          isLoading = false;
        });
        return;
      }

      final sourcePath = result.files.single.path;
      if (sourcePath == null || sourcePath.trim().isEmpty) {
        throw Exception('Invalid audio path');
      }

      final savedPath = await copyAudioToAppStorage(sourcePath);

      await _audioPlayer.stop();
      await _audioPlayer.setFilePath(savedPath);

      final duration = _audioPlayer.duration ?? Duration.zero;
      final totalSeconds = duration.inMilliseconds / 1000;

      final provider = context.read<EditorProvider>();
      final videoDuration = _getVideoTotalDuration(provider);

      final autoTrimEnd = totalSeconds > videoDuration && videoDuration > 0
          ? videoDuration
          : totalSeconds;

      if (!mounted) return;

      setState(() {
        selectedAudioPath = savedPath;
        audioDuration = totalSeconds;
        trimStart = 0.0;
        trimEnd = autoTrimEnd;
        currentPosition = 0.0;
      });

      provider.setMusic(savedPath);
      provider.setAudioTrim(start: trimStart, end: trimEnd);

      _showMessage('Audio selected successfully');
    } catch (_) {
      _showMessage('Failed to pick audio');
    } finally {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> togglePlayPause() async {
    if (selectedAudioPath == null || selectedAudioPath!.trim().isEmpty) {
      _showMessage('Please select audio first');
      return;
    }

    try {
      if (isPlaying) {
        await _audioPlayer.pause();
      } else {
        final current = _audioPlayer.position.inMilliseconds / 1000;
        if (current < trimStart || current >= trimEnd) {
          await _audioPlayer.seek(
            Duration(milliseconds: (trimStart * 1000).round()),
          );
        }
        await _audioPlayer.play();
      }
    } catch (_) {
      _showMessage('Unable to play audio');
    }
  }

  Future<void> removeAudio() async {
    await _audioPlayer.stop();

    if (!mounted) return;

    setState(() {
      selectedAudioPath = null;
      audioDuration = 0.0;
      trimStart = 0.0;
      trimEnd = 0.0;
      currentPosition = 0.0;
      isPlaying = false;
    });

    final provider = context.read<EditorProvider>();
    provider.removeMusic();

    _showMessage('Audio removed');
  }

  Future<void> replaceAudio() async {
    await pickAudio();
  }

  void updateTrimStart(double value) {
    final newStart = value.clamp(0.0, audioDuration);

    if (newStart >= trimEnd) return;

    setState(() {
      trimStart = newStart;
      if (currentPosition < trimStart) {
        currentPosition = trimStart;
      }
    });

    context.read<EditorProvider>().setAudioTrim(
      start: trimStart,
      end: trimEnd,
    );
  }

  void updateTrimEnd(double value) {
    final newEnd = value.clamp(0.0, audioDuration);

    if (newEnd <= trimStart) return;

    setState(() {
      trimEnd = newEnd;
      if (currentPosition > trimEnd) {
        currentPosition = trimStart;
      }
    });

    context.read<EditorProvider>().setAudioTrim(
      start: trimStart,
      end: trimEnd,
    );
  }

  Future<void> seekAudio(double value) async {
    if (selectedAudioPath == null) return;

    final safeValue = value.clamp(trimStart, trimEnd);
    await _audioPlayer.seek(
      Duration(milliseconds: (safeValue * 1000).round()),
    );

    if (!mounted) return;

    setState(() {
      currentPosition = safeValue;
    });
  }

  void goNext() {
    final provider = context.read<EditorProvider>();

    if (selectedAudioPath != null) {
      provider.setMusic(selectedAudioPath);
      provider.setAudioTrim(
        start: trimStart,
        end: trimEnd,
      );
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TransitionSelectionScreen(),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(message),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  String _formatDuration(double seconds) {
    final totalSeconds = seconds.floor();
    final minutes = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.watch<EditorProvider>();
    final videoDuration = _getVideoTotalDuration(provider);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Music Selection',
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
                _buildHeaderCard(videoDuration),
                const SizedBox(height: 16),
                _buildAudioDetailsCard(),
                const SizedBox(height: 16),
                _buildTrimCard(videoDuration),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: ElevatedButton(
                onPressed: isLoading ? null : goNext,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(58),
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 0,
                ),
                child: isLoading
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
                    : const Text(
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

  Widget _buildHeaderCard(double videoDuration) {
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
            'Add Background Music',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pick music, preview it, and trim it to fit your slideshow duration.',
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
                child: _HeaderChip(
                  icon: Icons.music_note_rounded,
                  label: selectedAudioPath == null ? 'No Audio' : 'Audio Ready',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeaderChip(
                  icon: Icons.timer_rounded,
                  label: _formatDuration(videoDuration),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAudioDetailsCard() {
    final theme = Theme.of(context);
    final fileName = selectedAudioPath == null
        ? 'No audio selected'
        : p.basename(selectedAudioPath!);

    return _SectionCard(
      title: 'Selected Music',
      subtitle: 'Choose audio from device storage and preview it before export.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6C63FF).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.library_music_rounded,
                    color: Color(0xFF6C63FF),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isLoading
                      ? null
                      : (selectedAudioPath == null ? pickAudio : replaceAudio),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 0,
                  ),
                  icon: Icon(
                    selectedAudioPath == null
                        ? Icons.audio_file_rounded
                        : Icons.swap_horiz_rounded,
                  ),
                  label: Text(
                    selectedAudioPath == null ? 'Pick Audio' : 'Replace Audio',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (selectedAudioPath != null) ...[
                const SizedBox(width: 10),
                SizedBox(
                  height: 52,
                  child: FilledButton.tonal(
                    onPressed: togglePlayPause,
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      foregroundColor: theme.colorScheme.onSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (selectedAudioPath != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: removeAudio,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.brightness == Brightness.dark
                      ? Colors.red.withOpacity(0.18)
                      : Colors.red.shade50,
                  foregroundColor: Colors.red,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text(
                  'Remove Audio',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          if (selectedAudioPath != null) ...[
            const SizedBox(height: 16),
            Text(
              'Playback Preview',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Slider(
              value: currentPosition.clamp(
                trimStart,
                trimEnd > trimStart ? trimEnd : trimStart + 0.1,
              ),
              min: trimStart,
              max: trimEnd > trimStart ? trimEnd : trimStart + 0.1,
              onChanged: seekAudio,
            ),
            Row(
              children: [
                Text(
                  _formatDuration(currentPosition),
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.65),
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDuration(trimEnd),
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrimCard(double videoDuration) {
    final theme = Theme.of(context);
    final effectiveAudioLength = trimEnd > trimStart ? trimEnd - trimStart : 0.0;
    final isAudioShorter = effectiveAudioLength < videoDuration;
    final isAudioLonger = effectiveAudioLength > videoDuration;

    return _SectionCard(
      title: 'Trim Audio',
      subtitle: 'Set the exact audio range to use in the final exported video.',
      child: selectedAudioPath == null
          ? Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Text(
            'Select audio first to enable trimming controls',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.65),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      )
          : Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trim Start',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          Slider(
            value: trimStart.clamp(
              0.0,
              trimEnd > 0 ? trimEnd - 0.1 : 0.0,
            ),
            min: 0.0,
            max: trimEnd > 0 ? trimEnd - 0.1 : 0.1,
            onChanged: updateTrimStart,
          ),
          Row(
            children: [
              Text(
                'Start',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
              const Spacer(),
              Text(
                _formatDuration(trimStart),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Trim End',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          Slider(
            value: trimEnd.clamp(trimStart + 0.1, audioDuration),
            min: trimStart + 0.1,
            max: audioDuration > trimStart + 0.1
                ? audioDuration
                : trimStart + 0.1,
            onChanged: updateTrimEnd,
          ),
          Row(
            children: [
              Text(
                'End',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
              const Spacer(),
              Text(
                _formatDuration(trimEnd),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _DurationBadge(
                  label: 'Music Length',
                  value: _formatDuration(effectiveAudioLength),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DurationBadge(
                  label: 'Slideshow',
                  value: _formatDuration(videoDuration),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Slideshow Duration: ${_formatDuration(videoDuration)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                if (isAudioShorter)
                  Text(
                    'Selected audio is shorter than slideshow. Video can continue with silence after music ends.',
                    style: TextStyle(
                      color:
                      theme.colorScheme.onSurface.withOpacity(0.65),
                      height: 1.45,
                    ),
                  ),
                if (isAudioLonger)
                  Text(
                    'Selected audio is longer than slideshow. Extra music after video end will not be used.',
                    style: TextStyle(
                      color:
                      theme.colorScheme.onSurface.withOpacity(0.65),
                      height: 1.45,
                    ),
                  ),
                if (!isAudioShorter && !isAudioLonger)
                  Text(
                    'Audio length is well aligned with slideshow duration.',
                    style: TextStyle(
                      color:
                      theme.colorScheme.onSurface.withOpacity(0.65),
                      height: 1.45,
                    ),
                  ),
              ],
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

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DurationBadge extends StatelessWidget {
  final String label;
  final String value;

  const _DurationBadge({
    required this.label,
    required this.value,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.65),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}