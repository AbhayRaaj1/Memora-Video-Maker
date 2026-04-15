import 'package:hive/hive.dart';

import '../../features/models/export_history_model.dart';
import '../../features/models/project_model.dart';
import 'hive_boxes.dart';
import 'hive_keys.dart';

class LocalStorageService {
  Box get _projectsBox => Hive.box(HiveBoxes.projects);
  Box get _exportHistoryBox => Hive.box(HiveBoxes.exportHistory);
  Box get _settingsBox => Hive.box(HiveBoxes.settings);

  Future<void> saveProject(ProjectModel project) async {
    await _projectsBox.put(project.id, project.toMap());
  }

  List<ProjectModel> getAllProjects() {
    return _projectsBox.values
        .map((e) => ProjectModel.fromMap(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  ProjectModel? getProjectById(String id) {
    final data = _projectsBox.get(id);
    if (data == null) return null;

    return ProjectModel.fromMap(Map<String, dynamic>.from(data));
  }

  Future<void> deleteProject(String id) async {
    await _projectsBox.delete(id);
  }

  Future<void> saveExportHistory(ExportHistoryModel item) async {
    await _exportHistoryBox.put(item.id, item.toMap());
  }
  Future<void> renameProject({
    required String projectId,
    required String newName,
  }) async {
    final allProjects = getAllProjects();

    final index = allProjects.indexWhere((project) => project.id == projectId);
    if (index == -1) {
      throw Exception('Project not found');
    }

    final oldProject = allProjects[index];

    final updatedProject = oldProject.copyWith(
      name: newName,
      updatedAt: DateTime.now(),
    );

    await saveProject(updatedProject);
  }

  List<ExportHistoryModel> getAllExportHistory() {
    return _exportHistoryBox.values
        .map((e) => ExportHistoryModel.fromMap(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) => b.exportedAt.compareTo(a.exportedAt));
  }

  Future<void> clearExportHistory() async {
    await _exportHistoryBox.clear();
  }

  Future<void> saveSetting(String key, dynamic value) async {
    await _settingsBox.put(key, value);
  }

  T? getSetting<T>(String key) {
    return _settingsBox.get(key) as T?;
  }

  Future<void> saveDefaultEditorSettings({
    required String aspectRatio,
    required String resolution,
    required double imageDuration,
    required String transitionType,
  }) async {
    await _settingsBox.put(HiveKeys.defaultAspectRatio, aspectRatio);
    await _settingsBox.put(HiveKeys.defaultResolution, resolution);
    await _settingsBox.put(HiveKeys.defaultImageDuration, imageDuration);
    await _settingsBox.put(HiveKeys.defaultTransitionType, transitionType);
  }

}