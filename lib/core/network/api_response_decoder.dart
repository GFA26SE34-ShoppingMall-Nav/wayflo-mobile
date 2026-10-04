import 'dart:convert';

abstract final class ApiResponseDecoder {
  static Map<String, dynamic>? tryDecodeMap(Object? value) {
    Object? decoded = value;

    if (decoded is String) {
      try {
        decoded = jsonDecode(decoded);
      } on FormatException {
        return null;
      }
    }

    if (decoded is! Map) return null;

    return decoded.map(
      (key, item) => MapEntry<String, dynamic>(key.toString(), item),
    );
  }
}
