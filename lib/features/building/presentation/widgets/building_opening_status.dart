/// Daily hours supplied by BE. Unknown/ambiguous schedules are not guessed.
bool? buildingIsOpen(String? opening, String? closing, DateTime localTime) {
  int? minutes(String? value) {
    final match = RegExp(
      r'^(\d{2}):(\d{2})(?::\d{2})?$',
    ).firstMatch(value?.trim() ?? '');
    if (match == null) return null;
    final hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    return hour < 24 && minute < 60 ? hour * 60 + minute : null;
  }

  final start = minutes(opening), end = minutes(closing);
  if (start == null || end == null || start == end) return null;
  final now = localTime.hour * 60 + localTime.minute;
  return start < end ? now >= start && now < end : now >= start || now < end;
}
