import 'package:flutter/material.dart';
import 'package:productionflow/core/api/api_exception.dart';

/// The error state of every list and detail screen (R21). Each subclass of
/// [ApiException] gets its own sentence (F10); the switch has no default
/// (R6), so a new subclass does not compile until it has one too.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.onBack,
  });

  final ApiException error;
  final VoidCallback onRetry;

  /// Given on a detail screen. A 404 then offers "Go back" instead of Retry:
  /// asking again for something that is gone does not bring it back.
  final VoidCallback? onBack;

  static String messageFor(ApiException error) => switch (error) {
    NoConnectionException() => 'You are offline',
    UnauthorizedException() => 'Your session has ended. Sign in again.',
    NotFoundException() => 'This is gone',
    ClientErrorException(:final message) => message,
    ServerException(:final statusCode) =>
      'The server has a problem ($statusCode)',
    BadResponseException() => 'Unexpected data from the server',
  };

  @override
  Widget build(BuildContext context) {
    final back = error is NotFoundException ? onBack : null;
    final offline = error is NoConnectionException;
    return Center(
      // Scrolls when it does not fit, as EmptyView does (F6).
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(offline ? Icons.wifi_off : Icons.error_outline, size: 40),
            const SizedBox(height: 12),
            Text(
              messageFor(error),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (offline) ...[
              const SizedBox(height: 4),
              const Text('Check the connection and try again.'),
            ],
            const SizedBox(height: 12),
            if (back != null)
              FilledButton(onPressed: back, child: const Text('Go back'))
            else
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
