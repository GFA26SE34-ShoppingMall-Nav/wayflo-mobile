import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/utils/input_validation.dart';

void main() {
  test('accepts Unicode names and normalizes spaces before length checks', () {
    for (final name in [
      'An',
      'Nguyễn Thị Ánh',
      'Anne-Marie',
      'O’Connor',
      "O'Connor",
      '李明',
      'Nguye\u0302n',
      'A' * 50,
    ]) {
      expect(fullNameError(name), isNull, reason: name);
    }
    expect(normalizeName('  Nguyễn\u00a0  Thị  Ánh  '), 'Nguyễn Thị Ánh');
  });
  test('rejects invalid names and length boundaries', () {
    for (final name in [
      '',
      'A',
      'A' * 51,
      'Nguyễn123',
      '@@@###',
      'An😀',
      'An\nBinh',
      'An\tBinh',
      'An\u200bBinh',
      '-An',
      'An--Binh',
    ]) {
      expect(fullNameError(name), isNotNull, reason: name);
    }
    expect(fullNameError(null), isNotNull);
  });
}
