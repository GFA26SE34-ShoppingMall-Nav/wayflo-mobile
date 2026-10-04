class VisitorProfileDraft {
  VisitorProfileDraft({required this.fullName, required this.email});

  final String fullName;
  final String email;

  // Step 1: Occupation / User Type
  String? occupationCode;
  String? occupationTitle;

  // Step 2: Visit Purpose
  final Set<String> visitPurposeCodes = <String>{};
  final Set<String> visitPurposeTitles = <String>{};

  // Step 3: Preferred POI Categories
  final Set<String> preferredCategoryIds = <String>{};
  final Map<String, String> preferredCategoryNames = <String, String>{};

  String routeMode = 'FASTEST';
  bool personalizationEnabled = true;

  bool locationAllowed = false;
  double? latitude;
  double? longitude;
}
