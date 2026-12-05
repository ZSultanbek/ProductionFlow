import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/widgets/error_view.dart';

void main() {
  test('every ApiException has its own sentence (F10)', () {
    const errors = <ApiException>[
      NoConnectionException(),
      UnauthorizedException(),
      NotFoundException('/api/days/1'),
      ClientErrorException(409, 'move the scenes first'),
      ServerException(503),
      BadResponseException('place: "name" is int'),
    ];

    final messages = errors.map(ErrorView.messageFor).toSet();

    expect(messages, hasLength(errors.length));
    expect(messages, contains('The server has a problem (503)'));
    expect(messages, contains('move the scenes first'));
    // The field is for the log, not for the user.
    expect(messages, contains('Unexpected data from the server'));
  });

  testWidgets('a 404 on a detail screen offers Go back, not Retry', (
    tester,
  ) async {
    var back = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ErrorView(
          error: const NotFoundException('/api/days/1'),
          onRetry: () {},
          onBack: () => back++,
        ),
      ),
    );

    expect(find.text('Retry'), findsNothing);
    await tester.tap(find.text('Go back'));

    expect(back, 1);
  });

  testWidgets('offline shows the offline view with Retry', (tester) async {
    var retried = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ErrorView(
          error: const NoConnectionException(),
          onRetry: () => retried++,
          onBack: () {},
        ),
      ),
    );

    expect(find.text('You are offline'), findsOneWidget);
    await tester.tap(find.text('Retry'));

    expect(retried, 1);
  });
}
