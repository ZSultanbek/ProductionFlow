import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/projects/project.dart';
import 'package:productionflow/features/projects/project_repository.dart';

/// No network, always the same answers (R7): two projects, one I produce and
/// one I only crew on. [error] makes every call fail on demand.
class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository({
    this.error,
    this.delay = Duration.zero,
    List<Project>? projects,
  }) : _projects = projects ?? [deadAir, nightBus];

  ApiException? error;
  final Duration delay;
  final List<Project> _projects;

  static final deadAir = Project(
    id: 'p-dead-air',
    name: 'Dead Air',
    myRole: 'producer',
    createdAt: DateTime.utc(2026, 9, 1, 9),
    inviteCode: '3f9a0c2e7b1d4e8f',
    inviteUrl: 'https://productionflow.pages.dev/join/3f9a0c2e7b1d4e8f',
  );

  static final nightBus = Project(
    id: 'p-night-bus',
    name: 'Night Bus',
    myRole: 'crew',
    createdAt: DateTime.utc(2026, 8, 12, 9),
  );

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final failure = error;
    if (failure != null) throw failure;
  }

  @override
  Future<List<Project>> getAll() async {
    await _wait();
    return List.of(_projects);
  }

  @override
  Future<Project> create(String name) async {
    await _wait();
    final project = Project(
      id: 'p-${_projects.length + 1}',
      name: name,
      myRole: 'producer',
      createdAt: DateTime.utc(2026, 12, 1),
    );
    _projects.insert(0, project); // newest first, like the API
    return project;
  }
}
