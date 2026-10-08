class UserPreferences {
  final String routeMode;
  final List<String> preferredCategories;
  final List<String> preferredCategoryNames;
  final bool personalizationEnabled;
  final String occupation;
  final List<String> visitPurpose;

  const UserPreferences({
    required this.routeMode,
    required this.preferredCategories,
    this.preferredCategoryNames = const [],
    required this.personalizationEnabled,
    required this.occupation,
    required this.visitPurpose,
  });

  factory UserPreferences.defaultPreferences() {
    return const UserPreferences(
      routeMode: 'ELEVATOR',
      preferredCategories: [],
      preferredCategoryNames: [],
      personalizationEnabled: false,
      occupation: 'OFFICE_WORKER',
      visitPurpose: [],
    );
  }
}
