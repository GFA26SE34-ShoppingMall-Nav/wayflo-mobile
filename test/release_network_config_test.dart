import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Android production rejects cleartext and has no local HTTP override',
    () {
      final manifest = File(
        'android/app/src/release/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(manifest, isNot(contains('demo_network_security_config')));
    },
  );
  test(
    'Development profiles have explicit hosts; launch has no conflicting override',
    () {
      for (final entry in {
        'usb': 'localhost',
        'emulator': '10.0.2.2',
      }.entries) {
        final config =
            jsonDecode(
                  File(
                    'env/android-${entry.key}.example.json',
                  ).readAsStringSync(),
                )
                as Map;
        expect(Uri.parse(config['API_BASE_URL'] as String).host, entry.value);
        expect(config['GOONG_API_KEY'], isEmpty);
      }
      final launch =
          jsonDecode(File('.vscode/launch.json').readAsStringSync()) as Map;
      expect(launch['configurations'], hasLength(4));
      for (final profile in launch['configurations'] as List) {
        expect(profile['args'], hasLength(1));
        expect(
          (profile['args'] as List).single,
          startsWith('--dart-define-from-file='),
        );
      }
    },
  );
}
