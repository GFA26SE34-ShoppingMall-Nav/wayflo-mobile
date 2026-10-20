import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';

class FakeNotificationSource implements NotificationSource {
  FakeNotificationSource({
    Map<String, bool>? preferences,
    List<WayfloNotification>? inbox,
  }) : _preferences =
           preferences ??
           const {'EVENT': true, 'PROMOTION': true, 'ACCOUNT': true},
       _inbox = inbox ?? const [];

  Map<String, bool> _preferences;
  final List<WayfloNotification> _inbox;

  @override
  Future<List<WayfloNotification>> inbox({
    String? type,
    bool unreadOnly = false,
    int page = 0,
    int size = 20,
  }) async => _inbox
      .where(
        (item) =>
            (type == null || item.type == type) && (!unreadOnly || !item.read),
      )
      .skip(page * size)
      .take(size)
      .toList();

  @override
  Future<Map<String, bool>> preferences() async => _preferences;

  @override
  Future<Map<String, bool>> updatePreferences(Map<String, bool> values) async {
    _preferences = Map<String, bool>.from(values);
    return _preferences;
  }

  @override
  Future<int> unreadCount() async => _inbox.where((item) => !item.read).length;

  @override
  Future<void> markRead(String notificationId) async {}

  @override
  Future<void> markAllRead() async {}

  @override
  Future<List<Map<String, dynamic>>> devices() async => const [];

  @override
  Future<Map<String, dynamic>> registerDevice({
    required String token,
    required String platform,
  }) async => {'token': token, 'platform': platform};

  @override
  Future<void> unregisterDevice(String token) async {}
}
