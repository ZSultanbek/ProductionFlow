import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/api/json_field.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';

void main() {
  test('readField returns the value when the type is right', () {
    expect(readField<num>({'count': 3}, 'count'), 3);
    expect(readField<String?>({'note': null}, 'note'), isNull);
  });

  test('a wrong type becomes BadResponseException naming resource and field '
      '(R15)', () {
    expect(
      () => parseOrThrow(
        'shooting day',
        () => readField<num>({'scene_count': '3'}, 'scene_count'),
      ),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          allOf(contains('shooting day'), contains('"scene_count"')),
        ),
      ),
    );
  });

  test('a missing field is reported the same way', () {
    expect(
      () => parseOrThrow('project', () => readField<String>({}, 'name')),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          contains('"name" is Null'),
        ),
      ),
    );
  });

  test('a date that is not a date names its field', () {
    expect(
      () => parseOrThrow(
        'shooting day',
        () => readDate({'shoot_date': 'tomorrow'}, 'shoot_date'),
      ),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          contains('"shoot_date" is not a date'),
        ),
      ),
    );
  });

  test('a cast that fails the old way is caught too', () {
    expect(
      () => parseOrThrow('place', () => ('x' as dynamic) as int),
      throwsA(isA<BadResponseException>()),
    );
  });
}
