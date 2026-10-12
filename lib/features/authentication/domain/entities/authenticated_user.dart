class AuthenticatedUser {
  const AuthenticatedUser({
    required this.accountId,
    required this.email,
    required this.fullName,
    required this.role,
    required this.accountStatus,
    this.buildingId,
  });

  final String accountId;
  final String email;
  final String fullName;
  final String role;
  final String accountStatus;

  /// The building a manager or staff member works in; null for other roles.
  final String? buildingId;
}
