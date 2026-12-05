import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/auth/auth_session.dart';

const _json = <String, dynamic>{
  'token': 'eyJhbGciOi',
  'expires_at': '2026-11-09T09:00:00Z',
  'user': {
    'id': 'u-1',
    'email': 'madina@example.kz',
    'display_name': 'Madina',
    'created_at': '2026-11-02T09:00:00Z',
  },
};

void main() {
  test('fromJson reads the token, the date and the nested user', () {
    final session = AuthSession.fromJson(_json);

    expect(session.token, 'eyJhbGciOi');
    expect(session.expiresAt, DateTime.utc(2026, 11, 9, 9));
    expect(session.user.displayName, 'Madina');
  });

  test('toJson and fromJson round-trip', () {
    final session = AuthSession.fromJson(_json);

    final again = AuthSession.fromJson(session.toJson());

    expect(again.toJson(), session.toJson());
    expect(again.user.email, 'madina@example.kz');
  });

  test('a wrong type inside the user names the field', () {
    final broken = {
      ..._json,
      'user': {'id': 'u-1', 'email': 42, 'display_name': 'Madina'},
    };

    expect(
      () => parseOrThrow('login', () => AuthSession.fromJson(broken)),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          contains('"email"'),
        ),
      ),
    );
  });
}
