import 'package:productionflow/features/projects/project.dart';

abstract interface class ProjectRepository {
  /// The projects I am in, newest first.
  Future<List<Project>> getAll();

  /// I become the producer of the new project.
  Future<Project> create(String name);
}
