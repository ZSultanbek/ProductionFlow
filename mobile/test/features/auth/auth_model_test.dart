import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/auth/auth_model.dart';

import '../../fakes/fakes.dart';

void main() {
  late MemorySecureStore store;
  late FakeAuthRepository repo;
  late AuthModel model;

  setUp(() {
    store = MemorySecureStore();
    repo = FakeAuthRepository();
    model = AuthModel(repo, store, signedIn: false);
  });

  test('login stores the token and signs in', () async {
    await model.login('madina@example.kz', 'correct horse');

    expect(model.signedIn, isTrue);
    expect(store.token, 'fake-token');
    expect(model.user?.email, 'madina@example.kz');
    expect(model.error, isNull);
  });

  test('a wrong password keeps us out and stores nothing', () async {
    await model.login('madina@example.kz', 'wrong');

    expect(model.signedIn, isFalse);
    expect(store.token, isNull);
    expect(model.error, isA<UnauthorizedException>());
    expect(model.busy, isFalse);
  });

  test('offline: the error is NoConnection and nothing is stored', () async {
    repo.error = const NoConnectionException();

    await model.login('madina@example.kz', 'correct horse');

    expect(model.error, isA<NoConnectionException>());
    expect(store.token, isNull);
  });

  test('register with a taken email reports the conflict', () async {
    await model.register('Madina', 'taken@example.kz', 'correct horse');

    expect(model.signedIn, isFalse);
    expect(
      model.error,
      isA<ClientErrorException>().having((e) => e.code, 'code', 'email_taken'),
    );
  });

  test('sign out deletes the token (R29)', () async {
    await model.login('madina@example.kz', 'correct horse');

    await model.signOut();

    expect(model.signedIn, isFalse);
    expect(store.token, isNull);
    expect(model.user, isNull);
  });

  test('after a restart offline we stay signed in, without a name', () async {
    store.token = 'kept';
    repo.error = const NoConnectionException();
    final restarted = AuthModel(repo, store, signedIn: true);

    await restarted.loadUser();

    expect(restarted.signedIn, isTrue);
    expect(restarted.user, isNull);
    expect(restarted.userError, isA<NoConnectionException>());
    expect(store.token, 'kept');
  });
}
