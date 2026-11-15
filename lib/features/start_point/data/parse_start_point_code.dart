final _bare = RegExp(r'^[A-Z0-9]{8}$');

String? parseStartPointCode(String? raw) {
  final text = raw?.trim();
  if (text == null || text.isEmpty) return null;
  var candidate = text;
  final uri = Uri.tryParse(text);
  if (uri != null && uri.hasScheme && uri.pathSegments.isNotEmpty) {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    final at = segments.lastIndexOf('s');
    if (at < 0 || at + 1 >= segments.length) return null;
    candidate = segments[at + 1];
  }
  final normalized = candidate.toUpperCase().replaceAll(
    RegExp(r'[^A-Z0-9]'),
    '',
  );
  return _bare.hasMatch(normalized) ? normalized : null;
}

String formatStartPointCode(String code) =>
    code.length == 8 ? '${code.substring(0, 4)}-${code.substring(4)}' : code;
