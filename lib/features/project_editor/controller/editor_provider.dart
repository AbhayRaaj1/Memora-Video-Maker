import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/storage/hive_keys.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../models/overlay_item.dart';
import '../../models/project_model.dart';
import '../../models/sticker_item.dart';

class EditorProvider extends ChangeNotifier {
  final LocalStorageService _storageService = LocalStorageService();

  String? projectId;
  String projectName = 'Untitled Project';

  List<String> photoPaths = [];
  List<double> imageDurations = [];

  String? musicPath;
  double audioTrimStart = 0.0;
  double audioTrimEnd = 0.0;

  String transitionType = 'fade';
  double transitionDuration = 1.0;

  String aspectRatio = '9:16';
  String resolution = '720p';
  double speed = 1.0;
  double defaultImageDuration = 3.0;

  String selectedTool = 'text';

  double brightness = 0.0;
  double contrast = 1.0;
  double saturation = 1.0;

  String? selectedSticker;
  double stickerScale = 1.0;
  String stickerPosition = 'center';

  Map<String, dynamic> filterSettings = {};
  List<StickerItem> stickers = [];
  List<OverlayItem> overlays = [];

  String overlayText = '';
  String textPosition = 'bottom';
  double textSize = 32.0;
  String textColor = 'white';

  double textOffsetX = 0.0;
  double textOffsetY = 0.0;
  double textScale = 1.0;

  double stickerOffsetX = 0.0;
  double stickerOffsetY = 0.0;
  double stickerLiveScale = 1.0;

  DateTime? createdAt;
  DateTime? updatedAt;

  int currentImageIndex = 0;

  // Dark mode
  bool isDarkMode = false;

  bool get hasPhotos => photoPaths.isNotEmpty;
  bool get hasMusic => musicPath != null && musicPath!.trim().isNotEmpty;
  bool get hasOverlayText => overlayText.trim().isNotEmpty;
  bool get hasSticker =>
      selectedSticker != null && selectedSticker!.trim().isNotEmpty;

  Offset get textOffset => Offset(textOffsetX, textOffsetY);
  Offset get stickerOffset => Offset(stickerOffsetX, stickerOffsetY);

  Future<void> loadDefaultEditorSettings() async {
    final savedAspectRatio =
    _storageService.getSetting<String>(HiveKeys.defaultAspectRatio);
    final savedResolution =
    _storageService.getSetting<String>(HiveKeys.defaultResolution);
    final savedTransitionType =
    _storageService.getSetting<String>(HiveKeys.defaultTransitionType);
    final savedImageDuration =
    _storageService.getSetting<double>(HiveKeys.defaultImageDuration);

    aspectRatio = savedAspectRatio ?? '9:16';
    resolution = savedResolution ?? '720p';
    transitionType = savedTransitionType ?? 'fade';
    defaultImageDuration = savedImageDuration ?? 3.0;

    _safeNotify();
  }

  Future<void> loadThemeMode() async {
    isDarkMode =
        _storageService.getSetting<bool>(HiveKeys.appThemePreference) ?? false;
    _safeNotify();
  }

  Future<void> setDarkMode(bool value) async {
    isDarkMode = value;
    await _storageService.saveSetting(HiveKeys.appThemePreference, value);
    _safeNotify();
  }

  Future<void> createNewProject() async {
    final now = DateTime.now();

    await loadDefaultEditorSettings();

    projectId = now.millisecondsSinceEpoch.toString();
    projectName = 'Untitled Project';

    photoPaths = [];
    imageDurations = [];

    musicPath = null;
    audioTrimStart = 0.0;
    audioTrimEnd = 0.0;

    transitionDuration = 1.0;
    speed = 1.0;

    selectedTool = 'text';

    brightness = 0.0;
    contrast = 1.0;
    saturation = 1.0;

    selectedSticker = null;
    stickerScale = 1.0;
    stickerPosition = 'center';

    filterSettings = {};
    stickers = [];
    overlays = [];

    overlayText = '';
    textPosition = 'bottom';
    textSize = 32.0;
    textColor = 'white';

    textOffsetX = 0.0;
    textOffsetY = 0.0;
    textScale = 1.0;

    stickerOffsetX = 0.0;
    stickerOffsetY = 0.0;
    stickerLiveScale = 1.0;

    currentImageIndex = 0;

    createdAt = now;
    updatedAt = now;

    _safeNotify();
  }

  void setCurrentImageIndex(int index) {
    if (photoPaths.isEmpty) {
      if (currentImageIndex != 0) {
        currentImageIndex = 0;
        _safeNotify();
      }
      return;
    }

    final newIndex = index.clamp(0, photoPaths.length - 1);
    if (newIndex != currentImageIndex) {
      currentImageIndex = newIndex;
      _safeNotify();
    }
  }

  void setProjectName(String name) {
    projectName = name.trim().isEmpty ? 'Untitled Project' : name.trim();
    _touch();
  }

  void setPhotos(List<String> photos) {
    final oldDurations = List<double>.from(imageDurations);

    photoPaths = List<String>.from(photos);

    if (oldDurations.length == photoPaths.length) {
      imageDurations = oldDurations;
    } else {
      imageDurations = List.generate(
        photoPaths.length,
            (index) =>
        index < oldDurations.length ? oldDurations[index] : defaultImageDuration,
      );
    }

    currentImageIndex = 0;
    _touch();
  }

  void addPhotos(List<String> photos) {
    photoPaths.addAll(photos);
    imageDurations.addAll(
      List.generate(photos.length, (_) => defaultImageDuration),
    );

    if (photoPaths.isNotEmpty && currentImageIndex >= photoPaths.length) {
      currentImageIndex = photoPaths.length - 1;
    }

    _touch();
  }

  void addCameraPhoto(String path) {
    photoPaths.add(path);
    imageDurations.add(defaultImageDuration);

    if (photoPaths.isNotEmpty) {
      currentImageIndex = photoPaths.length - 1;
    }

    _touch();
  }

  void removePhoto(int index) {
    if (index < 0 || index >= photoPaths.length) return;

    photoPaths.removeAt(index);

    if (index < imageDurations.length) {
      imageDurations.removeAt(index);
    }

    if (photoPaths.isEmpty) {
      currentImageIndex = 0;
    } else if (currentImageIndex >= photoPaths.length) {
      currentImageIndex = photoPaths.length - 1;
    }

    _touch();
  }

  void reorderPhotos(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= photoPaths.length ||
        newIndex < 0 ||
        newIndex > photoPaths.length) {
      return;
    }

    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    final photo = photoPaths.removeAt(oldIndex);
    final duration = imageDurations.removeAt(oldIndex);

    photoPaths.insert(newIndex, photo);
    imageDurations.insert(newIndex, duration);

    if (currentImageIndex == oldIndex) {
      currentImageIndex = newIndex;
    } else if (oldIndex < currentImageIndex && newIndex >= currentImageIndex) {
      currentImageIndex -= 1;
    } else if (oldIndex > currentImageIndex && newIndex <= currentImageIndex) {
      currentImageIndex += 1;
    }

    _touch();
  }

  void setImageDuration(int index, double value) {
    if (index < 0 || index >= imageDurations.length) return;
    imageDurations[index] = value.clamp(1.0, 30.0);
    _touch();
  }

  void increaseImageDuration(int index) {
    if (index < 0 || index >= imageDurations.length) return;

    if (imageDurations[index] < 30.0) {
      imageDurations[index] += 0.5;
      _touch();
    }
  }

  void decreaseImageDuration(int index) {
    if (index < 0 || index >= imageDurations.length) return;

    if (imageDurations[index] > 1.0) {
      imageDurations[index] -= 0.5;
      _touch();
    }
  }

  Future<void> applyDefaultDuration(double value) async {
    defaultImageDuration = value.clamp(1.0, 30.0);
    imageDurations = List.generate(photoPaths.length, (_) => defaultImageDuration);

    await _saveDefaultImageDuration(defaultImageDuration);
    _touch();
  }

  void setMusic(String? path) {
    musicPath = path;
    _touch();
  }

  void setAudioTrim({
    required double start,
    required double end,
  }) {
    audioTrimStart = start;
    audioTrimEnd = end;
    _touch();
  }

  void removeMusic() {
    musicPath = null;
    audioTrimStart = 0.0;
    audioTrimEnd = 0.0;
    _touch();
  }

  Future<void> setTransitionType(String value) async {
    transitionType = value;
    await _saveDefaultTransitionType(value);
    _touch();
  }

  void setTransitionDuration(double value) {
    transitionDuration = value.clamp(0.2, 3.0);
    _touch();
  }

  Future<void> setAspectRatio(String value) async {
    aspectRatio = value;
    await _saveDefaultAspectRatio(value);
    _touch();
  }

  Future<void> setResolution(String value) async {
    resolution = value;
    await _saveDefaultResolution(value);
    _touch();
  }

  void setSpeed(double value) {
    speed = value.clamp(0.25, 3.0);
    _touch();
  }

  void setSelectedTool(String tool) {
    if (selectedTool == tool) return;
    selectedTool = tool;
    _safeNotify();
  }

  void setBrightness(double value) {
    brightness = value.clamp(-1.0, 1.0);
    _touch();
  }

  void setContrast(double value) {
    contrast = value.clamp(0.5, 3.0);
    _touch();
  }

  void setSaturation(double value) {
    saturation = value.clamp(0.0, 3.0);
    _touch();
  }

  void setSelectedSticker(String? path) {
    selectedSticker = path;

    if (path == null || path.trim().isEmpty) {
      stickerOffsetX = 0.0;
      stickerOffsetY = 0.0;
      stickerLiveScale = 1.0;
      stickerScale = 1.0;
    }

    _touch();
  }

  void setStickerScale(double value) {
    final safeValue = value.clamp(0.5, 3.0);
    stickerScale = safeValue;
    stickerLiveScale = safeValue;
    _touch();
  }

  void setStickerLiveScale(double value) {
    stickerLiveScale = value.clamp(0.5, 3.0);
    _touch();
  }

  void setStickerPosition(String value) {
    stickerPosition = value;
    _touch();
  }

  void setStickerOffset(Offset offset) {
    stickerOffsetX = offset.dx;
    stickerOffsetY = offset.dy;
    _touch();
  }

  void updateStickerOffsetBy(Offset delta) {
    stickerOffsetX += delta.dx;
    stickerOffsetY += delta.dy;
    _touch();
  }

  void resetStickerTransform() {
    stickerOffsetX = 0.0;
    stickerOffsetY = 0.0;
    stickerLiveScale = selectedSticker != null ? stickerScale : 1.0;
    _touch();
  }

  void centerSticker() {
    stickerOffsetX = 0.0;
    stickerOffsetY = 0.0;
    _touch();
  }

  void setFilterSettings(Map<String, dynamic> value) {
    filterSettings = Map<String, dynamic>.from(value);
    _touch();
  }

  void addSticker(StickerItem sticker) {
    stickers.add(sticker);
    _touch();
  }

  void removeSticker(String id) {
    stickers.removeWhere((item) => item.id == id);
    _touch();
  }

  List<StickerItem> getStickersForImage(int imageIndex) {
    return stickers.where((item) {
      final dynamic rawIndex = _tryReadStickerImageIndex(item);

      if (rawIndex == null) return true;
      if (rawIndex is int) return rawIndex == imageIndex;
      return false;
    }).toList();
  }

  dynamic _tryReadStickerImageIndex(StickerItem item) {
    try {
      return (item as dynamic).imageIndex;
    } catch (_) {
      return null;
    }
  }

  void addOverlay(OverlayItem overlay) {
    overlays.add(overlay);
    _touch();
  }

  void removeOverlay(String id) {
    overlays.removeWhere((item) => item.id == id);
    _touch();
  }

  void setOverlayText(String value) {
    overlayText = value;

    if (overlayText.trim().isEmpty) {
      textOffsetX = 0.0;
      textOffsetY = 0.0;
      textScale = 1.0;
    }

    _touch();
  }

  void setTextPosition(String value) {
    textPosition = value;
    _touch();
  }

  void setTextSize(double value) {
    textSize = value.clamp(12.0, 120.0);
    _touch();
  }

  void setTextColor(String value) {
    textColor = value;
    _touch();
  }

  void setTextScale(double value) {
    textScale = value.clamp(0.6, 3.0);
    _touch();
  }

  void setTextOffset(Offset offset) {
    textOffsetX = offset.dx;
    textOffsetY = offset.dy;
    _touch();
  }

  void updateTextOffsetBy(Offset delta) {
    textOffsetX += delta.dx;
    textOffsetY += delta.dy;
    _touch();
  }

  void resetTextTransform() {
    textOffsetX = 0.0;
    textOffsetY = 0.0;
    textScale = 1.0;
    _touch();
  }

  void centerText() {
    textOffsetX = 0.0;
    textOffsetY = 0.0;
    _touch();
  }

  void clearOverlayText() {
    overlayText = '';
    textPosition = 'bottom';
    textSize = 32.0;
    textColor = 'white';
    textOffsetX = 0.0;
    textOffsetY = 0.0;
    textScale = 1.0;
    _touch();
  }

  void resetAllOverlayTransforms() {
    textOffsetX = 0.0;
    textOffsetY = 0.0;
    textScale = 1.0;

    stickerOffsetX = 0.0;
    stickerOffsetY = 0.0;
    stickerLiveScale = selectedSticker != null ? stickerScale : 1.0;

    _touch();
  }

  void applyTemplate({
    required String ratio,
    required String transition,
    required double imageDuration,
    double? transitionTime,
    double? videoSpeed,
    String? templateText,
  }) {
    aspectRatio = ratio;
    transitionType = transition;
    defaultImageDuration = imageDuration;

    if (transitionTime != null) {
      transitionDuration = transitionTime.clamp(0.2, 3.0);
    }

    if (videoSpeed != null) {
      speed = videoSpeed.clamp(0.25, 3.0);
    }

    if (templateText != null) {
      overlayText = templateText;
      textOffsetX = 0.0;
      textOffsetY = 0.0;
      textScale = 1.0;
    }

    if (photoPaths.isNotEmpty) {
      imageDurations = List.generate(
        photoPaths.length,
            (_) => imageDuration.clamp(1.0, 30.0),
      );
    }

    _touch();
  }

  ProjectModel toProjectModel() {
    final now = DateTime.now();

    final syncedFilterSettings = {
      ...filterSettings,
      'brightness': brightness,
      'contrast': contrast,
      'saturation': saturation,
      'selectedSticker': selectedSticker,
      'stickerScale': stickerScale,
      'stickerLiveScale': stickerLiveScale,
      'stickerPosition': stickerPosition,
      'stickerOffsetX': stickerOffsetX,
      'stickerOffsetY': stickerOffsetY,
      'textOffsetX': textOffsetX,
      'textOffsetY': textOffsetY,
      'textScale': textScale,
      'currentImageIndex': currentImageIndex,
      'isDarkMode': isDarkMode,
    };

    return ProjectModel(
      id: projectId ?? now.millisecondsSinceEpoch.toString(),
      name: projectName.trim().isEmpty ? 'Untitled Project' : projectName.trim(),
      photoPaths: List<String>.from(photoPaths),
      imageDurations: List<double>.from(imageDurations),
      musicPath: musicPath,
      audioTrimStart: audioTrimStart,
      audioTrimEnd: audioTrimEnd,
      transitionType: transitionType,
      transitionDuration: transitionDuration,
      aspectRatio: aspectRatio,
      resolution: resolution,
      speed: speed,
      defaultImageDuration: defaultImageDuration,
      stickers: List<StickerItem>.from(stickers),
      overlays: List<OverlayItem>.from(overlays),
      filterSettings: Map<String, dynamic>.from(syncedFilterSettings),
      overlayText: overlayText,
      textPosition: textPosition,
      textSize: textSize,
      textColor: textColor,
      createdAt: createdAt ?? now,
      updatedAt: updatedAt ?? now,
    );
  }

  void loadProject(ProjectModel project) {
    projectId = project.id;
    projectName = project.name;
    photoPaths = List<String>.from(project.photoPaths);
    imageDurations = List<double>.from(project.imageDurations);

    musicPath = project.musicPath;
    audioTrimStart = project.audioTrimStart;
    audioTrimEnd = project.audioTrimEnd;

    transitionType = project.transitionType;
    transitionDuration = project.transitionDuration;

    aspectRatio = project.aspectRatio;
    resolution = project.resolution;
    speed = project.speed;
    defaultImageDuration = project.defaultImageDuration;

    stickers = List<StickerItem>.from(project.stickers);
    overlays = List<OverlayItem>.from(project.overlays);
    filterSettings = Map<String, dynamic>.from(project.filterSettings);

    brightness = (filterSettings['brightness'] as num?)?.toDouble() ?? 0.0;
    contrast = (filterSettings['contrast'] as num?)?.toDouble() ?? 1.0;
    saturation = (filterSettings['saturation'] as num?)?.toDouble() ?? 1.0;

    selectedSticker = filterSettings['selectedSticker'] as String?;
    stickerScale = (filterSettings['stickerScale'] as num?)?.toDouble() ?? 1.0;
    stickerLiveScale =
        (filterSettings['stickerLiveScale'] as num?)?.toDouble() ?? stickerScale;

    stickerPosition = filterSettings['stickerPosition'] as String? ?? 'center';
    stickerOffsetX =
        (filterSettings['stickerOffsetX'] as num?)?.toDouble() ?? 0.0;
    stickerOffsetY =
        (filterSettings['stickerOffsetY'] as num?)?.toDouble() ?? 0.0;

    selectedTool = 'text';

    overlayText = project.overlayText;
    textPosition = project.textPosition;
    textSize = project.textSize;
    textColor = project.textColor;

    textOffsetX = (filterSettings['textOffsetX'] as num?)?.toDouble() ?? 0.0;
    textOffsetY = (filterSettings['textOffsetY'] as num?)?.toDouble() ?? 0.0;
    textScale = (filterSettings['textScale'] as num?)?.toDouble() ?? 1.0;
    currentImageIndex =
        (filterSettings['currentImageIndex'] as num?)?.toInt() ?? 0;

    isDarkMode = filterSettings['isDarkMode'] as bool? ?? isDarkMode;

    if (photoPaths.isEmpty) {
      currentImageIndex = 0;
    } else if (currentImageIndex >= photoPaths.length) {
      currentImageIndex = photoPaths.length - 1;
    }

    createdAt = project.createdAt;
    updatedAt = project.updatedAt;

    _safeNotify();
  }

  Future<void> resetEditor() async {
    await createNewProject();
  }

  Map<String, dynamic> buildExportData({
    required double previewWidth,
    required double previewHeight,
    required int videoWidth,
    required int videoHeight,
    int? imageIndex,
  }) {
    final currentIndex = imageIndex ?? currentImageIndex;

    final mappedTextX = previewWidth == 0
        ? 0.0
        : (textOffsetX / previewWidth) * videoWidth;

    final mappedTextY = previewHeight == 0
        ? 0.0
        : (textOffsetY / previewHeight) * videoHeight;

    final mappedStickerX = previewWidth == 0
        ? 0.0
        : (stickerOffsetX / previewWidth) * videoWidth;

    final mappedStickerY = previewHeight == 0
        ? 0.0
        : (stickerOffsetY / previewHeight) * videoHeight;

    return {
      'textOffsetX': mappedTextX,
      'textOffsetY': mappedTextY,
      'textScale': textScale,
      'stickerOffsetX': mappedStickerX,
      'stickerOffsetY': mappedStickerY,
      'stickerScale': stickerLiveScale,
      'imageIndex': currentIndex,
      'stickersForCurrentImage': getStickersForImage(currentIndex),

      'overlays': List<OverlayItem>.from(overlays),
      'brightness': brightness,
      'contrast': contrast,
      'saturation': saturation,
      'overlayText': overlayText,
      'textColor': textColor,
      'textSize': textSize,
      'textPosition': textPosition,
    };
  }

  Future<void> _saveDefaultAspectRatio(String value) async {
    await _storageService.saveSetting(HiveKeys.defaultAspectRatio, value);
  }

  Future<void> _saveDefaultResolution(String value) async {
    await _storageService.saveSetting(HiveKeys.defaultResolution, value);
  }

  Future<void> _saveDefaultTransitionType(String value) async {
    await _storageService.saveSetting(HiveKeys.defaultTransitionType, value);
  }

  Future<void> _saveDefaultImageDuration(double value) async {
    await _storageService.saveSetting(HiveKeys.defaultImageDuration, value);
  }

  void _touch() {
    updatedAt = DateTime.now();
    _safeNotify();
  }

  void _safeNotify() {
    if (hasListeners) {
      notifyListeners();
    }
  }
}