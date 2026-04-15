import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import 'controller/editor_provider.dart';
import 'timeline_editor_screen.dart';

class PhotoSelectionScreen extends StatefulWidget {
  const PhotoSelectionScreen({super.key});

  @override
  State<PhotoSelectionScreen> createState() => _PhotoSelectionScreenState();
}

class _PhotoSelectionScreenState extends State<PhotoSelectionScreen> {
  final ImagePicker _picker = ImagePicker();

  List<String> selectedPhotos = [];
  bool isProcessing = false;

  Future<String> copyImageToAppStorage(String sourcePath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final imageDir = Directory('${appDir.path}/images');

    if (!imageDir.existsSync()) {
      await imageDir.create(recursive: true);
    }

    final fileName =
        'img_${DateTime.now().millisecondsSinceEpoch}_${p.basename(sourcePath)}';

    final savedFile = File('${imageDir.path}/$fileName');
    await File(sourcePath).copy(savedFile.path);

    return savedFile.path;
  }

  Future<List<String>> copyImagesToAppStorage(List<String> sourcePaths) async {
    final List<String> savedPaths = [];

    for (final path in sourcePaths) {
      final file = File(path);
      if (!file.existsSync()) continue;

      final savedPath = await copyImageToAppStorage(path);
      savedPaths.add(savedPath);
    }

    return savedPaths;
  }

  Future<bool> _requestGalleryPermission() async {
    PermissionStatus status;

    if (Platform.isAndroid) {
      status = await Permission.photos.request();

      if (status.isGranted || status.isLimited) {
        return true;
      }

      status = await Permission.storage.request();
      if (status.isGranted) {
        return true;
      }
    } else {
      status = await Permission.photos.request();
      if (status.isGranted || status.isLimited) {
        return true;
      }
    }

    if (status.isPermanentlyDenied) {
      _showPermissionSettingsDialog(
        title: 'Gallery Permission Needed',
        message:
        'Gallery access is required to select photos. Please allow permission from app settings.',
      );
    } else {
      showMessage('Gallery permission denied');
    }

    return false;
  }

  Future<bool> _requestCameraPermission() async {
    final status = await Permission.camera.request();

    if (status.isGranted) {
      return true;
    }

    if (status.isPermanentlyDenied) {
      _showPermissionSettingsDialog(
        title: 'Camera Permission Needed',
        message:
        'Camera access is required to capture photos. Please allow permission from app settings.',
      );
    } else {
      showMessage('Camera permission denied');
    }

    return false;
  }

  void _showPermissionSettingsDialog({
    required String title,
    required String message,
  }) {
    if (!mounted) return;

    final theme = Theme.of(context);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            title,
            style: TextStyle(color: theme.colorScheme.onSurface),
          ),
          content: Text(
            message,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  Future<void> pickFromGallery() async {
    final hasPermission = await _requestGalleryPermission();
    if (!hasPermission) return;

    try {
      if (!mounted) return;
      setState(() {
        isProcessing = true;
      });

      final List<XFile> images = await _picker.pickMultiImage(
        imageQuality: 100,
      );

      if (images.isEmpty) {
        if (!mounted) return;
        setState(() {
          isProcessing = false;
        });
        return;
      }

      final originalPaths = images.map((e) => e.path).toList();
      final savedPaths = await copyImagesToAppStorage(originalPaths);

      if (!mounted) return;

      setState(() {
        selectedPhotos.addAll(savedPaths);
        isProcessing = false;
      });

      context.read<EditorProvider>().setPhotos(selectedPhotos);
      showMessage('${savedPaths.length} photo(s) selected');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isProcessing = false;
      });
      showMessage('Failed to pick images from gallery');
    }
  }

  Future<void> pickFromCamera() async {
    final hasPermission = await _requestCameraPermission();
    if (!hasPermission) return;

    try {
      if (!mounted) return;
      setState(() {
        isProcessing = true;
      });

      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 100,
      );

      if (image == null) {
        if (!mounted) return;
        setState(() {
          isProcessing = false;
        });
        return;
      }

      final savedPath = await copyImageToAppStorage(image.path);

      if (!mounted) return;

      setState(() {
        selectedPhotos.add(savedPath);
        isProcessing = false;
      });

      context.read<EditorProvider>().setPhotos(selectedPhotos);
      showMessage('Photo captured successfully');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isProcessing = false;
      });
      showMessage('Failed to capture image');
    }
  }

  void removeImage(int index) {
    if (index < 0 || index >= selectedPhotos.length) return;

    setState(() {
      selectedPhotos.removeAt(index);
    });

    context.read<EditorProvider>().setPhotos(selectedPhotos);
    showMessage('Photo removed');
  }

  void reorderImages(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }

      final item = selectedPhotos.removeAt(oldIndex);
      selectedPhotos.insert(newIndex, item);
    });

    context.read<EditorProvider>().setPhotos(selectedPhotos);
  }

  void showMessage(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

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

  void goNext() {
    if (selectedPhotos.isEmpty) {
      showMessage('Please select at least one image');
      return;
    }

    context.read<EditorProvider>().setPhotos(selectedPhotos);

    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.clearSnackBars();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TimelineEditorScreen(
          photoPaths: selectedPhotos,
        ),
      ),
    );
  }

  void openReorderSheet() {
    if (selectedPhotos.length < 2) {
      showMessage('Add at least 2 photos to reorder');
      return;
    }

    final theme = Theme.of(context);
    final tempPhotos = List<String>.from(selectedPhotos);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final sheetTheme = Theme.of(context);

            return Container(
              height: MediaQuery.of(context).size.height * 0.82,
              decoration: BoxDecoration(
                color: sheetTheme.colorScheme.surface,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 56,
                    height: 6,
                    decoration: BoxDecoration(
                      color: sheetTheme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Reorder Photos',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Press and hold any photo card, then drag it to change slideshow order.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: sheetTheme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: tempPhotos.length,
                      onReorder: (oldIndex, newIndex) {
                        setModalState(() {
                          if (newIndex > oldIndex) {
                            newIndex -= 1;
                          }

                          final item = tempPhotos.removeAt(oldIndex);
                          tempPhotos.insert(newIndex, item);
                        });
                      },
                      itemBuilder: (_, index) {
                        return _ReorderTile(
                          key: ValueKey('${tempPhotos[index]}_$index'),
                          imagePath: tempPhotos[index],
                          index: index,
                        );
                      },
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(54),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  selectedPhotos = tempPhotos;
                                });
                                context
                                    .read<EditorProvider>()
                                    .setPhotos(selectedPhotos);
                                Navigator.pop(sheetContext);
                                showMessage('Photo order updated');
                              },
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(54),
                                backgroundColor: const Color(0xFF6C63FF),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text('Apply'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void openPreviewDialog(int initialIndex) {
    if (selectedPhotos.isEmpty) return;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(12),
          child: _PhotoPreviewViewer(
            photos: selectedPhotos,
            initialIndex: initialIndex,
          ),
        );
      },
    );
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
          'Select Photos',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Container(
                  width: double.infinity,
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
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.white24,
                            child: Icon(
                              Icons.photo_library_rounded,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Choose photos for your slideshow',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Pick images from gallery or camera, preview them in grid view, remove unwanted items, and reorder before moving ahead.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.92),
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.photo_library_rounded,
                              label: 'Gallery',
                              onTap: isProcessing ? null : pickFromGallery,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.photo_camera_rounded,
                              label: 'Camera',
                              onTap: isProcessing ? null : pickFromCamera,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedPhotos.isEmpty
                            ? 'No photos selected yet'
                            : '${selectedPhotos.length} photo(s) selected',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (selectedPhotos.length > 1)
                      TextButton.icon(
                        onPressed: openReorderSheet,
                        icon: const Icon(Icons.swap_vert_rounded),
                        label: const Text('Reorder'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: selectedPhotos.isEmpty
                    ? const _EmptyState()
                    : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                  itemCount: selectedPhotos.length,
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.82,
                  ),
                  itemBuilder: (_, index) {
                    return _PhotoGridCard(
                      imagePath: selectedPhotos[index],
                      index: index,
                      onDelete: () => removeImage(index),
                      onTap: () => openPreviewDialog(index),
                    );
                  },
                ),
              ),
            ],
          ),
          if (isProcessing)
            Container(
              color: Colors.black.withOpacity(0.16),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: ElevatedButton(
            onPressed: isProcessing ? null : goNext,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(58),
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade400,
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
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white24,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.collections_outlined,
                size: 54,
                color: Color(0xFF6C63FF),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No photos selected',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start by selecting photos from gallery or camera. You can preview, delete, and reorder them before creating your slideshow.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoGridCard extends StatelessWidget {
  final String imagePath;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const _PhotoGridCard({
    required this.imagePath,
    required this.index,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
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
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(22),
                        ),
                        child: Image.file(
                          File(imagePath),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return Container(
                              color: theme.colorScheme.surfaceContainerHighest,
                              alignment: Alignment.center,
                              child: const Icon(Icons.broken_image_rounded),
                            );
                          },
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          '#${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: InkWell(
                        onTap: onDelete,
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.92),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.delete_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tap to preview',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Use reorder button to change slideshow sequence.',
                      style: TextStyle(
                        fontSize: 11.8,
                        height: 1.4,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReorderTile extends StatelessWidget {
  final String imagePath;
  final int index;

  const _ReorderTile({
    super.key,
    required this.imagePath,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(
            File(imagePath),
            width: 58,
            height: 58,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) {
              return Container(
                width: 58,
                height: 58,
                color: theme.colorScheme.surfaceContainerHighest,
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_rounded),
              );
            },
          ),
        ),
        title: Text(
          'Photo ${index + 1}',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          'Press and hold the drag icon to move',
          style: TextStyle(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
        trailing: ReorderableDragStartListener(
          index: index,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.drag_handle_rounded,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoPreviewViewer extends StatefulWidget {
  final List<String> photos;
  final int initialIndex;

  const _PhotoPreviewViewer({
    required this.photos,
    required this.initialIndex,
  });

  @override
  State<_PhotoPreviewViewer> createState() => _PhotoPreviewViewerState();
}

class _PhotoPreviewViewerState extends State<_PhotoPreviewViewer> {
  late final PageController _pageController;
  late int currentIndex;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(
              children: [
                Text(
                  'Preview ${currentIndex + 1}/${widget.photos.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.photos.length,
              onPageChanged: (value) {
                setState(() {
                  currentIndex = value;
                });
              },
              itemBuilder: (_, index) {
                return InteractiveViewer(
                  child: Center(
                    child: Image.file(
                      File(widget.photos[index]),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) {
                        return const Icon(
                          Icons.broken_image_rounded,
                          color: Colors.white,
                          size: 42,
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}