import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/projects/project.dart';

const _json = <String, dynamic>{
  'id': 'p-1',
  'name': 'Dead Air',
  'my_role': 'producer',
  'invite_code': '3f9a0c2e7b1d4e8f',
  'invite_url': 'https://productionflow.pages.dev/join/3f9a0c2e7b1d4e8f',
  'created_at': '2026-11-02T09:00:00Z',
};

void main() {
  test('fromJson reads every field and parses the date', () {
    final project = Project.fromJson(_json);

    expect(project.name, 'Dead Air');
    expect(project.createdAt, DateTime.utc(2026, 11, 2, 9));
    expect(project.inviteUrl, endsWith('/join/3f9a0c2e7b1d4e8f'));
    expect(project.canEdit, isTrue);
  });

  test('crew: the invite is null and canEdit is false', () {
    final project = Project.fromJson({
      ..._json,
      'my_role': 'crew',
      'invite_code': null,
      'invite_url': null,
    });

    expect(project.inviteCode, isNull);
    expect(project.inviteUrl, isNull);
    expect(project.canEdit, isFalse);
  });

  test('toJson and fromJson round-trip', () {
    final project = Project.fromJson(_json);

    expect(Project.fromJson(project.toJson()).toJson(), project.toJson());
  });

  test('a missing name is a BadResponseException naming the field', () {
    final broken = Map.of(_json)..remove('name');

    expect(
      () => parseOrThrow('project', () => Project.fromJson(broken)),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          allOf(contains('project'), contains('"name"')),
        ),
      ),
    );
  });
}
