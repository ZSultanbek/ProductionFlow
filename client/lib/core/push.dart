import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import 'router.dart';
import 'routes.dart';

// Push notifications on Android, through Firebase Cloud Messaging (US-09).
//
// The server sends one when a day someone is on moves; Android shows it even
// when the app is closed. Tapping it opens that day's call sheet.
//
// Firebase is configured from --dart-define values rather than a
// google-services.json, so the app builds and runs without any Firebase
// project — pushes are simply off. To turn them on, see the client README:
//
//   flutter run --dart-define-from-file=firebase.json
//
// Never on the web: there the Inbox refreshes itself while the tab is open.

const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
const String _appId = String.fromEnvironment('FIREBASE_APP_ID');
const String _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const String _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

/// Whether this build can receive pushes at all.
bool get pushConfigured =>
    !kIsWeb &&
    defaultTargetPlatform == TargetPlatform.android &&
    _apiKey.isNotEmpty &&
    _appId.isNotEmpty &&
    _senderId.isNotEmpty &&
    _projectId.isNotEmpty;

/// Lets code outside the widget tree (a push arriving) show a snack bar.
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

final pushProvider = Provider<PushService>((ref) {
  final service = PushService(ref);
  ref.onDispose(service._cancel);
  return service;
});

class PushService {
  PushService(this._ref);

  final Ref _ref;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  String? _token;
  bool _started = false;

  /// After login (and at launch when already logged in): ask for permission,
  /// tell the server this phone's token, and listen.
  Future<void> start() async {
    if (!pushConfigured || _started) {
      return;
    }
    _started = true;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: _apiKey,
            appId: _appId,
            messagingSenderId: _senderId,
            projectId: _projectId,
          ),
        );
      }
      final messaging = FirebaseMessaging.instance;
      // Android 13+ asks the person; older versions allow it by default.
      await messaging.requestPermission();

      // firebase_messaging 17 deprecates getToken/onTokenRefresh in favour of
      // register()/onRegistered. They still work; move over when the team has
      // a phone to test the new flow on.
      // ignore: deprecated_member_use
      _token = await messaging.getToken();
      await _register(_token);
      _subscriptions
        // ignore: deprecated_member_use
        ..add(messaging.onTokenRefresh.listen((token) {
          _token = token;
          _register(token);
        }))
        ..add(FirebaseMessaging.onMessage.listen(_whileOpen))
        ..add(FirebaseMessaging.onMessageOpenedApp.listen(_open));

      // The app was started by tapping a notification.
      final first = await messaging.getInitialMessage();
      if (first != null) {
        _open(first);
      }
    } on Object catch (error) {
      // Push is a convenience; the Inbox still works without it.
      debugPrint('push: could not start: $error');
      _started = false;
    }
  }

  /// Before logout, while the session token still works.
  Future<void> stop() async {
    _cancel();
    _started = false;
    final token = _token;
    _token = null;
    if (token == null) {
      return;
    }
    try {
      await _ref.read(backendProvider).unregisterDevice(token);
    } on Object catch (error) {
      debugPrint('push: could not unregister: $error');
    }
  }

  Future<void> _register(String? token) async {
    if (token == null) {
      return;
    }
    try {
      await _ref.read(backendProvider).registerDevice(token);
    } on Object catch (error) {
      debugPrint('push: could not register: $error');
    }
  }

  /// Android does not show a push while the app is in front, so the app does:
  /// a snack bar, and the Inbox badge goes up.
  void _whileOpen(RemoteMessage message) {
    _ref.invalidate(inboxProvider);
    final note = message.notification;
    if (note == null) {
      return;
    }
    messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text([note.title, note.body].whereType<String>().join('\n')),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(label: 'Open', onPressed: () => _open(message)),
      ),
    );
  }

  /// Tapped: open the day that moved.
  void _open(RemoteMessage message) {
    _ref.invalidate(inboxProvider);
    final projectId = message.data['project_id'];
    final dayId = message.data['day_id'];
    if (projectId is String && dayId is String) {
      _ref.read(routerProvider).go(Routes.day(projectId, dayId));
    }
  }

  void _cancel() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }
}
