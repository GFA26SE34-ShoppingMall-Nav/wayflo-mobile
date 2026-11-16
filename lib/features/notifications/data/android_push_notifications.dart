import 'dart:convert';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';

/// Associates this Android installation with the current WayFlo session.
class AndroidPushNotifications {
  AndroidPushNotifications(this._source, {this.resolveLogo});

  final Future<String?> Function(Map<String, dynamic>)? resolveLogo;

  final NotificationSource Function() _source;
  static const _tray = MethodChannel('wayflo/push');

  FirebaseMessaging? _messaging;
  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _foreground;
  Future<void> _pending = Future<void>.value();
  String? _deviceToken;
  String? _registeredToken;
  bool _active = false;
  StreamSubscription<RemoteMessage>? _opened;
  Future<void> Function(Map<String, dynamic>)? _openHandler;
  final _pendingOpens = <Map<String, dynamic>>[];
  final _handledOpens = <String>{};

  void attachOpenHandler(Future<void> Function(Map<String, dynamic>) handler) {
    _openHandler = handler;
    final pending = List<Map<String, dynamic>>.of(_pendingOpens);
    _pendingOpens.clear();
    for (final data in pending) {
      unawaited(_open(data));
    }
  }

  Future<void> _open(Map<String, dynamic> data) async {
    if (!_active) return;
    final handler = _openHandler;
    if (handler == null) {
      _pendingOpens.add(data);
      return;
    }
    final id = data['notificationId']?.toString() ?? '';
    if (id.isEmpty || !_handledOpens.add(id)) return;
    await handler(data);
  }

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> start() {
    if (!_isAndroid || _active) return Future<void>.value();
    _active = true;
    return _serialize(() async {
      if (!_active) return;
      await Firebase.initializeApp();
      final messaging = _messaging = FirebaseMessaging.instance;
      _opened = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        unawaited(_open(message.data));
      });
      _tray.setMethodCallHandler((call) async {
        if (call.method == 'opened' && call.arguments is String) {
          await _open(
            Map<String, dynamic>.from(
              jsonDecode(call.arguments as String) as Map,
            ),
          );
        }
      });
      final initial = await messaging.getInitialMessage();
      if (initial != null) unawaited(_open(initial.data));
      final nativeOpen = await _tray.invokeMethod<String>('consumeOpen');
      if (nativeOpen != null) {
        unawaited(
          _open(Map<String, dynamic>.from(jsonDecode(nativeOpen) as Map)),
        );
      }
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
      await _opened?.cancel();
      _opened = null;
      _pendingOpens.clear();
      _handledOpens.clear();
      _openHandler = null;
      _tray.setMethodCallHandler(null);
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
    String? logoUrl;
    try {
      logoUrl = await resolveLogo
          ?.call(message.data)
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      // The notification still appears when artwork cannot be loaded.
    }
    if (!_active) return;
    try {
      await _tray.invokeMethod<void>('show', {
        'title': notification.title ?? 'WayFlo',
        'logoUrl': logoUrl,
        'body': notification.body ?? '',
        'tag': message.messageId,
        'data': jsonEncode(message.data),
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
