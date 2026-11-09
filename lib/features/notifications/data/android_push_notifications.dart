import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';

/// Associates this Android installation with the current WayFlo session.
class AndroidPushNotifications {
  AndroidPushNotifications(this._source);

  final NotificationSource Function() _source;
  static const _tray = MethodChannel('wayflo/push');

  FirebaseMessaging? _messaging;
  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _foreground;
  Future<void> _pending = Future<void>.value();
  String? _deviceToken;
  String? _registeredToken;
  bool _active = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> start() {
    if (!_isAndroid || _active) return Future<void>.value();
    _active = true;
    return _serialize(() async {
      if (!_active) return;
      await Firebase.initializeApp();
      final messaging = _messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();
      if (!_active ||
          permission.authorizationStatus != AuthorizationStatus.authorized) {
        return;
      }

      _tokenRefresh = messaging.onTokenRefresh.listen((token) {
        unawaited(_serialize(() => _register(token)));
      });
      _foreground = FirebaseMessaging.onMessage.listen((message) {
        if (_active) unawaited(_showForeground(message));
      });
      await messaging.setAutoInitEnabled(true);
      await _register(await messaging.getToken());
    });
  }

  Future<void> stop() {
    if (!_isAndroid) return Future<void>.value();
    _active = false;
    return _serialize(() async {
      await _tokenRefresh?.cancel();
      await _foreground?.cancel();
      _tokenRefresh = null;
      _foreground = null;
      final token = _deviceToken;
      _deviceToken = null;
      _registeredToken = null;
      try {
        if (token != null) await _source().unregisterDevice(token);
      } finally {
        try {
          final messaging = _messaging;
          if (messaging != null) {
            try {
              await messaging.setAutoInitEnabled(false);
            } finally {
              await messaging.deleteToken();
            }
          }
        } finally {
          await _tray.invokeMethod<void>('clear');
        }
      }
    });
  }

  Future<void> _register(String? token) async {
    if (!_active ||
        token == null ||
        token.isEmpty ||
        token == _registeredToken) {
      return;
    }
    final previous = _registeredToken;
    _deviceToken = token;
    await _source().registerDevice(token: token, platform: 'ANDROID');
    _registeredToken = token;
    if (previous != null && previous != token) {
      await _source().unregisterDevice(previous);
    }
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    try {
      await _tray.invokeMethod<void>('show', {
        'title': notification.title ?? 'WayFlo',
        'body': notification.body ?? '',
        'tag': message.messageId,
      });
    } catch (error) {
      debugPrint('[AndroidPush] Display failed (${error.runtimeType}).');
    }
  }

  Future<void> _serialize(Future<void> Function() operation) {
    _pending = _pending.then((_) async {
      try {
        await operation();
      } catch (error) {
        debugPrint('[AndroidPush] Operation failed (${error.runtimeType}).');
      }
    });
    return _pending;
  }
}
