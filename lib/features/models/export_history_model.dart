class ExportHistoryModel {
  final String id;
  final String projectId;
  final String projectName;
  final String outputPath;
  final String resolution;
  final DateTime exportedAt;

  ExportHistoryModel({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.outputPath,
    required this.resolution,
    required this.exportedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'projectId': projectId,
      'projectName': projectName,
      'outputPath': outputPath,
      'resolution': resolution,
      'exportedAt': exportedAt.toIso8601String(),
    };
  }

  factory ExportHistoryModel.fromMap(Map<String, dynamic> map) {
    return ExportHistoryModel(
      id: map['id'] ?? '',
      projectId: map['projectId'] ?? '',
      projectName: map['projectName'] ?? '',
      outputPath: map['outputPath'] ?? '',
      resolution: map['resolution'] ?? '720p',
      exportedAt: DateTime.tryParse(map['exportedAt'] ?? '') ?? DateTime.now(),
    );
  }
}