import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/projects/project.dart';
import 'package:productionflow/features/projects/project_repository.dart';

class HttpProjectRepository implements ProjectRepository {
  HttpProjectRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Project>> getAll() async {
    // One page. Nobody is in a hundred productions; if that ever changes,
    // follow next_cursor here.
    final json = await _api.get('/api/projects', {'limit': '100'});
    return parseOrThrow('projects', () {
      final list = (json as Map<String, dynamic>)['data'] as List<dynamic>;
      return [
        for (final e in list) Project.fromJson(e as Map<String, dynamic>),
      ];
    });
  }

  @override
  Future<Project> create(String name) async {
    final json = await _api.post('/api/projects', {'name': name});
    return parseOrThrow(
      'project',
      () => Project.fromJson(json as Map<String, dynamic>),
    );
  }
}
