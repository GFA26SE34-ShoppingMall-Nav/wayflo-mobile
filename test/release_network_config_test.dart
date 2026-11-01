import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Android release rejects public cleartext and only allows USB loopback',
    () {
      final manifest = File(
        'android/app/src/release/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(manifest, isNot(contains('demo_network_security_config')));
      expect(manifest, contains('@xml/usb_network_security_config'));
      final policy = File(
        'android/app/src/release/res/xml/usb_network_security_config.xml',
      ).readAsStringSync();
      expect(
        policy,
        contains('<base-config cleartextTrafficPermitted="false"'),
      );
      final domains = RegExp(
        r'<domain[^>]*>([^<]+)</domain>',
      ).allMatches(policy).map((match) => match.group(1)).toSet();
      expect(domains, {'localhost', '127.0.0.1'});
      expect(policy, isNot(contains('includeSubdomains="true"')));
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
