import 'package:isar/isar.dart';
part 'projects_model.g.dart';

@collection
class ProjectModel {
  Id id = Isar.autoIncrement;
  @Index()
  late String name;
  late int canvas; // 0 - 16-9 1- 1:1 ... 
  String? draftData; // JSON string storing canvas draft state
}
