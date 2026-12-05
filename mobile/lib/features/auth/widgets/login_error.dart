import 'package:flutter/material.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/widgets/error_view.dart';

/// Why signing in failed, in the words of a login form.
class LoginError extends StatelessWidget {
  const LoginError({super.key, required this.error});

  final ApiException error;

  // On this screen a 401 means the password, not an expired session, and a
  // 409 means the email is in use. Everything else reads as it does anywhere.
  static String messageFor(ApiException error) => switch (error) {
    UnauthorizedException() => 'Wrong email or password',
    ClientErrorException(code: 'email_taken') =>
      'This email already has an account',
    NoConnectionException() ||
    NotFoundException() ||
    ClientErrorException() ||
    ServerException() ||
    BadResponseException() => ErrorView.messageFor(error),
  };

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      messageFor(error),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
