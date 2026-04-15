import 'overlay_item.dart';
import 'sticker_item.dart';

class ProjectModel {
  final String id;
  final String name;
  final List<String> photoPaths;
  final List<double> imageDurations;
  final String? musicPath;
  final double audioTrimStart;
  final double audioTrimEnd;
  final String transitionType;
  final double transitionDuration;
  final String aspectRatio;
  final String resolution;
  final double speed;
  final double defaultImageDuration;
  final List<StickerItem> stickers;
  final List<OverlayItem> overlays;
  final Map<String, dynamic> filterSettings;
  final String overlayText;
  final String textPosition;
  final double textSize;
  final String textColor;
  final DateTime createdAt;
  final DateTime updatedAt;

  ProjectModel({
    required this.id,
    required String name,
    required this.photoPaths,
    required this.imageDurations,
    required this.musicPath,
    required this.audioTrimStart,
    required this.audioTrimEnd,
    required this.transitionType,
    required this.transitionDuration,
    required this.aspectRatio,
    required this.resolution,
    required this.speed,
    required this.defaultImageDuration,
    required this.stickers,
    required this.overlays,
    required this.filterSettings,
    required this.overlayText,
    required this.textPosition,
    required this.textSize,
    required this.textColor,
    required this.createdAt,
    required this.updatedAt,
  }) : name = name.trim().isEmpty ? 'Untitled Project' : name.trim();

  ProjectModel copyWith({
    String? id,
    String? name,
    List<String>? photoPaths,
    List<double>? imageDurations,
    String? musicPath,
    double? audioTrimStart,
    double? audioTrimEnd,
    String? transitionType,
    double? transitionDuration,
    String? aspectRatio,
    String? resolution,
    double? speed,
    double? defaultImageDuration,
    List<StickerItem>? stickers,
    List<OverlayItem>? overlays,
    Map<String, dynamic>? filterSettings,
    String? overlayText,
    String? textPosition,
    double? textSize,
    String? textColor,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProjectModel(
      id: id ?? this.id,
      name: name ?? this.name,
      photoPaths: photoPaths ?? this.photoPaths,
      imageDurations: imageDurations ?? this.imageDurations,
      musicPath: musicPath ?? this.musicPath,
      audioTrimStart: audioTrimStart ?? this.audioTrimStart,
      audioTrimEnd: audioTrimEnd ?? this.audioTrimEnd,
      transitionType: transitionType ?? this.transitionType,
      transitionDuration: transitionDuration ?? this.transitionDuration,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      resolution: resolution ?? this.resolution,
      speed: speed ?? this.speed,
      defaultImageDuration:
      defaultImageDuration ?? this.defaultImageDuration,
      stickers: stickers ?? this.stickers,
      overlays: overlays ?? this.overlays,
      filterSettings: filterSettings ?? this.filterSettings,
      overlayText: overlayText ?? this.overlayText,
      textPosition: textPosition ?? this.textPosition,
      textSize: textSize ?? this.textSize,
      textColor: textColor ?? this.textColor,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'photoPaths': photoPaths,
      'imageDurations': imageDurations,
      'musicPath': musicPath,
      'audioTrimStart': audioTrimStart,
      'audioTrimEnd': audioTrimEnd,
      'transitionType': transitionType,
      'transitionDuration': transitionDuration,
      'aspectRatio': aspectRatio,
      'resolution': resolution,
      'speed': speed,
      'defaultImageDuration': defaultImageDuration,
      'stickers': stickers.map((e) => e.toMap()).toList(),
      'overlays': overlays.map((e) => e.toMap()).toList(),
      'filterSettings': {
        ...filterSettings,
      },
      'overlayText': overlayText,
      'textPosition': textPosition,
      'textSize': textSize,
      'textColor': textColor,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ProjectModel.fromMap(Map<String, dynamic> map) {
    return ProjectModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      photoPaths: List<String>.from(map['photoPaths'] ?? []),
      imageDurations: List<double>.from(
        (map['imageDurations'] ?? []).map((e) => (e as num).toDouble()),
      ),
      musicPath: map['musicPath'],
      audioTrimStart: (map['audioTrimStart'] ?? 0.0).toDouble(),
      audioTrimEnd: (map['audioTrimEnd'] ?? 0.0).toDouble(),
      transitionType: map['transitionType'] ?? 'fade',
      transitionDuration: (map['transitionDuration'] ?? 1.0).toDouble(),
      aspectRatio: map['aspectRatio'] ?? '9:16',
      resolution: map['resolution'] ?? '720p',
      speed: (map['speed'] ?? 1.0).toDouble(),
      defaultImageDuration:
      (map['defaultImageDuration'] ?? 3.0).toDouble(),
      stickers: (map['stickers'] as List? ?? [])
          .map((e) => StickerItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      overlays: (map['overlays'] as List? ?? [])
          .map((e) => OverlayItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      filterSettings: map['filterSettings'] != null
          ? Map<String, dynamic>.from(map['filterSettings'])
          : {},
      overlayText: map['overlayText'] ?? '',
      textPosition: map['textPosition'] ?? 'bottom',
      textSize: (map['textSize'] ?? 32.0).toDouble(),
      textColor: map['textColor'] ?? 'white',
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt'] ?? '') ?? DateTime.now(),
    );
  }
}