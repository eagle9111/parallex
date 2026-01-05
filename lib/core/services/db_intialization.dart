import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import '../db/models/projects_model.dart';

class DatabaseService {
  static Isar? _isar;

  static Future<Isar> initialize() async {
    if (_isar != null) return _isar!;

    final dir = await getApplicationDocumentsDirectory();

    _isar = await Isar.open(
      [ProjectModelSchema],
      directory: dir.path,
    );

    debugPrint("${dir.path}, Isar instance attached successfully");

    return _isar!;
  }

  static Isar get instance {
    if (_isar == null) {
      throw Exception("Isar not initialized. Call initialize() first.");
    }
    return _isar!;
  }
}
