import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Release demo HTTP allowlist matches the configured Wi-Fi API host', () {
    final env = File('env/android-wifi.json');
    if (!env.existsSync()) {
      markTestSkipped(
        'Local Wi-Fi configuration is not available on this machine.',
      );
      return;
    }
    final config = jsonDecode(env.readAsStringSync()) as Map<String, dynamic>;
    final uri = Uri.parse(config['API_BASE_URL'] as String);
    if (uri.scheme != 'http') return;
    final xml = File(
      'android/app/src/release/res/xml/demo_network_security_config.xml',
    ).readAsStringSync();
    final hosts = RegExp(
      r'<domain\b[^>]*>([^<]+)</domain>',
    ).allMatches(xml).map((match) => match.group(1)!.trim()).toList();
    expect(
      hosts,
      contains(uri.host),
      reason: 'The release APK must allow its configured local HTTP backend.',
    );
    expect(xml, contains('<base-config cleartextTrafficPermitted="false" />'));
  });
}
