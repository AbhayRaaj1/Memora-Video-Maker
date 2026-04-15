import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../editor_tools/speed_control_screen.dart';
import '../editor_tools/text_overlay_screen.dart';
import '../editor_tools/transition_selection_screen.dart';
import '../export/exported_videos_screen.dart';
import '../project_editor/controller/editor_provider.dart';
import '../project_editor/photo_selection_screen.dart';
import '../projects/my_projects_screen.dart';
import '../settings/settings_screen.dart';
import '../../core/services/share_service.dart';
import '../../core/services/rating_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryItems = [
      _HomeItem(
        title: 'Create New Video',
        subtitle: 'Start a new slideshow project',
        icon: Icons.add_circle_rounded,
        onTap: () {
          context.read<EditorProvider>().createNewProject();

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const PhotoSelectionScreen(),
            ),
          );
        },
      ),
      _HomeItem(
        title: 'My Projects',
        subtitle: 'Open saved draft projects',
        icon: Icons.folder_rounded,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const MyProjectsScreen(),
            ),
          );
        },
      ),
      _HomeItem(
        title: 'Exported Videos',
        subtitle: 'View saved exported videos',
        icon: Icons.video_library_rounded,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ExportedVideosScreen(),
            ),
          );
        },
      ),
      _HomeItem(
        title: 'Settings',
        subtitle: 'Manage app preferences',
        icon: Icons.settings_rounded,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const SettingsScreen(),
            ),
          );
        },
      ),
    ];

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Text(
          AppConstants.appName,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert_rounded,
              color: theme.colorScheme.onSurface,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (value) async {
              switch (value) {
                case 'text_overlay':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TextOverlayScreen(),
                    ),
                  );
                  break;
                case 'transitions':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TransitionSelectionScreen(),
                    ),
                  );
                  break;
                case 'speed_control':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SpeedControlScreen(),
                    ),
                  );
                  break;
                case 'share_app':
                   ShareService.shareApp();
                  break;

                case 'rate_us':
                  RatingService.showRating(context);
                  break;
              }
            },
            itemBuilder: (context) => const [
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'share_app',
                child: Row(
                  children: [
                    Icon(Icons.share_rounded, size: 20),
                    SizedBox(width: 10),
                    Text('Share App'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'rate_us',
                child: Row(
                  children: [
                    Icon(Icons.star_rate_rounded, size: 20),
                    SizedBox(width: 10),
                    Text('Rate Us'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HomeHeaderCard(
                onCreateTap: () {
                  context.read<EditorProvider>().createNewProject();

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PhotoSelectionScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              Text(
                'Main Features',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: primaryItems.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.95,
                ),
                itemBuilder: (context, index) {
                  final item = primaryItems[index];
                  return _HomeCard(item: item);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  _HomeItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}

class _HomeHeaderCard extends StatelessWidget {
  final VoidCallback onCreateTap;
  const _HomeHeaderCard({required this.onCreateTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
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
            color: const Color(0xFF6C63FF).withOpacity(0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.movie_creation_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Create Amazing\nVideo Stories',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Turn your photos into beautiful slideshow videos with music, effects, and transitions.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.88),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: onCreateTap,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF5B53F6),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Create New Video',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeCard extends StatelessWidget {
  final _HomeItem item;

  const _HomeCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: item.onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  item.icon,
                  color: const Color(0xFF6C63FF),
                  size: 28,
                ),
              ),
              const Spacer(),
              Text(
                item.title,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
