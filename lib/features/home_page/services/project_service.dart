import 'package:isar/isar.dart';
import '../../../core/db/models/projects_model.dart';
import '../../../core/services/db_intialization.dart';

class NewProjectRepository {
  static final Isar _isar = DatabaseService.instance;

  static Future<void> create({
    required String name,
    required int canvasCode,
  }) async {
    final project = ProjectModel()
      ..name = name
      ..canvas = canvasCode;

    await _isar.writeTxn(() async {
      await _isar.projectModels.put(project);
    });
  }

  static Future<void> delete(int id) async {
    await _isar.writeTxn(() async {
      await _isar.projectModels.delete(id);
    });
  }

  /// Returns a page of projects ordered by newest first (highest `id`).
  /// `page` is zero-based. `pageSize` is the number of items per page.
  ///
  /// Note: Some Isar versions don't support offset/limit on `findAll()`, so we
  /// fetch all items and slice in Dart. This is acceptable for small datasets.
  static Future<List<ProjectModel>> getAll({int page = 0, int pageSize = 20}) async {
    final List<ProjectModel> allItems = await _isar.projectModels.where().findAll();
    if (allItems.isEmpty) return [];

    // Newest first by id (autoIncrement) -> reverse the list
    final List<ProjectModel> newestFirst = allItems.reversed.toList();

    final int start = page * pageSize;
    if (start >= newestFirst.length) return [];
    final int end = (start + pageSize) > newestFirst.length ? newestFirst.length : (start + pageSize);

    return newestFirst.sublist(start, end);
  }

  static Future<List<ProjectModel>> search(String name) {
    return _isar.projectModels
        .filter()
        .nameContains(name, caseSensitive: false)
        .findAll();
  }

  /// Watch for any changes on the `projectModels` collection.
  /// Emits a void event when the collection is modified (create/update/delete).
  static Stream<void> watch() {
    return _isar.projectModels.watchLazy();
  }

  /// Save draft data for a project
  static Future<void> saveDraft(int projectId, String draftData) async {
    final project = await _isar.projectModels.get(projectId);
    if (project == null) return;
    
    project.draftData = draftData;
    await _isar.writeTxn(() async {
      await _isar.projectModels.put(project);
    });
  }

  /// Load draft data for a project
  static Future<String?> loadDraft(int projectId) async {
    final project = await _isar.projectModels.get(projectId);
    return project?.draftData;
  }

  /// Clear draft data for a project
  static Future<void> clearDraft(int projectId) async {
    final project = await _isar.projectModels.get(projectId);
    if (project == null) return;
    
    project.draftData = null;
    await _isar.writeTxn(() async {
      await _isar.projectModels.put(project);
    });
  }

}
