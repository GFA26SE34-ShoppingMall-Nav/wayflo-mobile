import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/utility_pin_icon.dart';

void main() {
  testWidgets(
    'native map uses a cached PNG of the shared Flutter elevator icon',
    (t) async {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      final first = utilityPinIconPng('ELEVATOR');
      expect(identical(first, utilityPinIconPng('ELEVATOR')), isTrue);
      await t.runAsync(() async {
        final value = await first;
        expect(value, startsWith('data:image/png;base64,'));
        final bytes = base64Decode(value.split(',').last);
        expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
        await File('build/utility-elevator-icon.png').writeAsBytes(bytes);
        await File('build/utility-elevator-icon.txt').writeAsString(value);
      });
    },
  );
}
