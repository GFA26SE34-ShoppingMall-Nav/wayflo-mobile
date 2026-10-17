class UserPreferences {
  final String routeMode;
  final List<String> preferredCategories;
  final List<String> preferredCategoryNames;
  final bool personalizationEnabled;
  final String occupation;
  final List<String> visitPurpose;

  /// False only when the API explicitly reports that no preferences exist yet.
  final bool isConfigured;

  const UserPreferences({
    required this.routeMode,
    required this.preferredCategories,
    this.preferredCategoryNames = const [],
    required this.personalizationEnabled,
    required this.occupation,
    required this.visitPurpose,
    this.isConfigured = true,
  });

  factory UserPreferences.defaultPreferences() {
    return const UserPreferences(
      routeMode: 'FASTEST',
      preferredCategories: [],
      preferredCategoryNames: [],
      personalizationEnabled: false,
      occupation: 'OFFICE_WORKER',
      visitPurpose: [],
    );
  }
}
