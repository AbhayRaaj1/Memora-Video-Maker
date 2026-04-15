import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/storage/hive_keys.dart';
import '../../core/storage/local_storage_service.dart';
import '../project_editor/controller/editor_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final LocalStorageService _storageService = LocalStorageService();

  bool _isLoading = true;

  String _defaultRatio = '9:16';
  String _defaultResolution = '720p';
  String _defaultTransition = 'fade';
  String _appTheme = 'light';
  String _saveLocation = 'app_folder';
  double _defaultImageDuration = 3.0;

  final List<Map<String, String>> _ratioOptions = const [
    {'label': '1:1', 'desc': 'Square post format'},
    {'label': '4:5', 'desc': 'Portrait social post'},
    {'label': '16:9', 'desc': 'Landscape video'},
    {'label': '9:16', 'desc': 'Reels / Shorts style'},
  ];

  final List<Map<String, String>> _resolutionOptions = const [
    {'label': '480p', 'desc': 'Light export size'},
    {'label': '720p', 'desc': 'Balanced quality'},
    {'label': '1080p', 'desc': 'High quality export'},
  ];

  final List<Map<String, dynamic>> _transitionOptions = const [
    {
      'label': 'Fade',
      'value': 'fade',
      'desc': 'Smooth fade effect',
      'icon': Icons.blur_on_rounded,
    },
    {
      'label': 'Slide',
      'value': 'slide',
      'desc': 'Slide between photos',
      'icon': Icons.swap_horiz_rounded,
    },
    {
      'label': 'Zoom',
      'value': 'zoom',
      'desc': 'Zoom style transition',
      'icon': Icons.zoom_in_rounded,
    },
    {
      'label': 'Dissolve',
      'value': 'dissolve',
      'desc': 'Soft dissolve blend',
      'icon': Icons.gradient_rounded,
    },
    {
      'label': 'Flip',
      'value': 'flip',
      'desc': 'Flip animation style',
      'icon': Icons.flip_rounded,
    },
    {
      'label': 'Motion',
      'value': 'motion',
      'desc': 'Basic motion transition',
      'icon': Icons.motion_photos_on_rounded,
    },
  ];

  final List<Map<String, String>> _themeOptions = const [
    {'label': 'Light', 'value': 'light', 'desc': 'Bright clean interface'},
    {'label': 'Dark', 'value': 'dark', 'desc': 'Dark premium interface'},
    {'label': 'System', 'value': 'system', 'desc': 'Follow device theme'},
  ];

  final List<Map<String, String>> _saveLocationOptions = const [
    {
      'label': 'App Folder',
      'value': 'app_folder',
      'desc': 'Save inside app export folder',
    },
    {
      'label': 'Device Storage',
      'value': 'device_storage',
      'desc': 'Save to visible device storage',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final provider = context.read<EditorProvider>();

      final ratio =
      _storageService.getSetting(HiveKeys.defaultAspectRatio) as String?;
      final resolution =
      _storageService.getSetting(HiveKeys.defaultResolution) as String?;
      final transition =
      _storageService.getSetting(HiveKeys.defaultTransitionType) as String?;
      final duration = _storageService.getSetting(HiveKeys.defaultImageDuration);
      final saveLocation =
      _storageService.getSetting(HiveKeys.saveLocationPreference) as String?;
      final appTheme =
      _storageService.getSetting(HiveKeys.appThemePreference) as String?;

      if (!mounted) return;

      setState(() {
        _defaultRatio = (ratio == null || ratio.trim().isEmpty) ? '9:16' : ratio;
        _defaultResolution =
        (resolution == null || resolution.trim().isEmpty)
            ? '720p'
            : resolution;
        _defaultTransition =
        (transition == null || transition.trim().isEmpty)
            ? 'fade'
            : transition;
        _defaultImageDuration = duration is num ? duration.toDouble() : 3.0;

        if (appTheme != null && appTheme.trim().isNotEmpty) {
          _appTheme = appTheme;
        } else {
          _appTheme = provider.isDarkMode ? 'dark' : 'light';
        }

        _saveLocation =
        (saveLocation == null || saveLocation.trim().isEmpty)
            ? 'app_folder'
            : saveLocation;

        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    try {
      await _storageService.saveSetting(key, value);

      if (!mounted) return;
      _showSnackBar('Preference saved');
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Save failed: $e');
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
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

  void _setRatio(String value) {
    setState(() {
      _defaultRatio = value;
    });
    _saveSetting(HiveKeys.defaultAspectRatio, value);
  }

  void _setResolution(String value) {
    setState(() {
      _defaultResolution = value;
    });
    _saveSetting(HiveKeys.defaultResolution, value);
  }

  void _setTransition(String value) {
    setState(() {
      _defaultTransition = value;
    });
    _saveSetting(HiveKeys.defaultTransitionType, value);
  }

  Future<void> _setTheme(String value) async {
    final provider = context.read<EditorProvider>();

    setState(() {
      _appTheme = value;
    });

    if (value == 'dark') {
      await provider.setDarkMode(true);
      await _saveSetting(HiveKeys.appThemePreference, 'dark');
    } else if (value == 'light') {
      await provider.setDarkMode(false);
      await _saveSetting(HiveKeys.appThemePreference, 'light');
    } else {
      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      final isDark = brightness == Brightness.dark;
      await provider.setDarkMode(isDark);
      await _saveSetting(HiveKeys.appThemePreference, 'system');
    }
  }

  void _setSaveLocation(String value) {
    setState(() {
      _saveLocation = value;
    });
    _saveSetting(HiveKeys.saveLocationPreference, value);
  }

  void _setDefaultDuration(double value) {
    setState(() {
      _defaultImageDuration = value;
    });
    _saveSetting(HiveKeys.defaultImageDuration, value);
  }

  Future<void> _resetAllSettings() async {
    final provider = context.read<EditorProvider>();

    setState(() {
      _defaultRatio = '9:16';
      _defaultResolution = '720p';
      _defaultTransition = 'fade';
      _appTheme = 'light';
      _saveLocation = 'app_folder';
      _defaultImageDuration = 3.0;
    });

    await provider.setDarkMode(false);

    await _saveSetting(HiveKeys.defaultAspectRatio, _defaultRatio);
    await _saveSetting(HiveKeys.defaultResolution, _defaultResolution);
    await _saveSetting(HiveKeys.defaultTransitionType, _defaultTransition);
    await _saveSetting(HiveKeys.appThemePreference, _appTheme);
    await _saveSetting(HiveKeys.saveLocationPreference, _saveLocation);
    await _saveSetting(HiveKeys.defaultImageDuration, _defaultImageDuration);

    if (!mounted) return;
    _showSnackBar('Settings reset to default');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Settings',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          _buildTopCard(),
          const SizedBox(height: 16),
          _buildRatioSection(),
          const SizedBox(height: 16),
          _buildResolutionSection(),
          const SizedBox(height: 16),
          _buildTransitionSection(),
          const SizedBox(height: 16),
          _buildThemeSection(),
          const SizedBox(height: 16),
          _buildSaveLocationSection(),
          const SizedBox(height: 16),
          _buildDurationSection(),
          const SizedBox(height: 16),
          _buildResetSection(),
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
            'Customize Your Defaults',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Set your default export format, transition, theme, save location, and editor preferences.',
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
                  label: _defaultRatio,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoChip(
                  icon: Icons.high_quality_rounded,
                  label: _defaultResolution,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatioSection() {
    return _SectionCard(
      title: 'Default Export Ratio',
      subtitle: 'Choose the ratio applied by default when starting a new project.',
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: _ratioOptions.map((item) {
          final label = item['label']!;
          final desc = item['desc']!;
          final isSelected = _defaultRatio == label;

          return GestureDetector(
            onTap: () => _setRatio(label),
            child: _SelectionCard(
              title: label,
              subtitle: desc,
              icon: Icons.crop_free_rounded,
              isSelected: isSelected,
              width: 156,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildResolutionSection() {
    return _SectionCard(
      title: 'Default Resolution',
      subtitle: 'Choose the default export quality.',
      child: Column(
        children: _resolutionOptions.map((item) {
          final label = item['label']!;
          final desc = item['desc']!;
          final isSelected = _defaultResolution == label;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => _setResolution(label),
              child: _ListSelectionCard(
                title: label,
                subtitle: desc,
                icon: Icons.hd_rounded,
                isSelected: isSelected,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTransitionSection() {
    return _SectionCard(
      title: 'Default Transition',
      subtitle: 'Applied by default between slideshow photos.',
      child: Column(
        children: _transitionOptions.map((item) {
          final label = item['label']!;
          final value = item['value']!;
          final desc = item['desc']!;
          final icon = item['icon'] as IconData;
          final isSelected = _defaultTransition == value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => _setTransition(value),
              child: _ListSelectionCard(
                title: label,
                subtitle: desc,
                icon: icon,
                isSelected: isSelected,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildThemeSection() {
    return _SectionCard(
      title: 'App Theme',
      subtitle: 'Choose how the interface should look.',
      child: Column(
        children: _themeOptions.map((item) {
          final label = item['label']!;
          final value = item['value']!;
          final desc = item['desc']!;
          final isSelected = _appTheme == value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => _setTheme(value),
              child: _ListSelectionCard(
                title: label,
                subtitle: desc,
                icon: value == 'dark'
                    ? Icons.dark_mode_rounded
                    : value == 'light'
                    ? Icons.light_mode_rounded
                    : Icons.settings_suggest_rounded,
                isSelected: isSelected,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSaveLocationSection() {
    return _SectionCard(
      title: 'Save Location',
      subtitle: 'Choose where exported videos should be stored.',
      child: Column(
        children: _saveLocationOptions.map((item) {
          final label = item['label']!;
          final value = item['value']!;
          final desc = item['desc']!;
          final isSelected = _saveLocation == value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => _setSaveLocation(value),
              child: _ListSelectionCard(
                title: label,
                subtitle: desc,
                icon: value == 'device_storage'
                    ? Icons.folder_open_rounded
                    : Icons.folder_copy_rounded,
                isSelected: isSelected,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDurationSection() {
    return _SectionCard(
      title: 'Default Image Duration',
      subtitle: 'Choose how long each image should stay on screen by default.',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: _defaultImageDuration,
                  min: 1.0,
                  max: 10.0,
                  divisions: 18,
                  label: '${_defaultImageDuration.toStringAsFixed(1)} sec',
                  onChanged: (value) {
                    setState(() {
                      _defaultImageDuration = value;
                    });
                  },
                  onChangeEnd: _setDefaultDuration,
                ),
              ),
              Container(
                width: 72,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Text(
                  '${_defaultImageDuration.toStringAsFixed(1)}s',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResetSection() {
    return _SectionCard(
      title: 'Reset Settings',
      subtitle: 'Restore all preferences to their default values.',
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _resetAllSettings,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text(
            'Reset All Settings',
            style: TextStyle(fontWeight: FontWeight.w700),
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
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13.2,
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

class _SelectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final double width;

  const _SelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: width,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0xFF6C63FF).withOpacity(0.10)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF6C63FF)
              : theme.colorScheme.outlineVariant,
          width: isSelected ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: isSelected
                ? const Color(0xFF6C63FF)
                : theme.colorScheme.onSurface.withOpacity(0.7),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12.2,
              height: 1.35,
              color: theme.colorScheme.onSurface.withOpacity(0.62),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListSelectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;

  const _ListSelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0xFF6C63FF).withOpacity(0.10)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF6C63FF)
              : theme.colorScheme.outlineVariant,
          width: isSelected ? 1.6 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF6C63FF).withOpacity(0.14)
                  : theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: isSelected
                  ? const Color(0xFF6C63FF)
                  : theme.colorScheme.onSurface.withOpacity(0.72),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.2,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.4,
                    height: 1.35,
                    color: theme.colorScheme.onSurface.withOpacity(0.62),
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
                : theme.colorScheme.onSurface.withOpacity(0.35),
          ),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: Colors.white,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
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