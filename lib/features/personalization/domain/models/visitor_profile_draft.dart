class VisitorProfileDraft {
  VisitorProfileDraft({required this.fullName, required this.email});

  final String fullName;
  final String email;
  String? userType;
  final Set<String> visitPurposes = <String>{};
  final Map<String, String> interests = <String, String>{};
  final Set<String> cuisines = <String>{};
  String? budget;
  bool locationAllowed = false;
  double? latitude;
  double? longitude;
}
