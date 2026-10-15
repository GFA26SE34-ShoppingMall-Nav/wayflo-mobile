class AuthenticatedUser {
  const AuthenticatedUser({
    required this.accountId,
    required this.email,
    required this.fullName,
    required this.role,
    required this.accountStatus,
    this.buildingId,
    this.mustChangePassword = false,
  });

  final String accountId;
  final String email;
  final String fullName;
  final String role;
  final String accountStatus;

  /// The building a manager or staff member works in; null for other roles.
  final String? buildingId;

  /// Whether the user must change their temporary password before proceeding.
  final bool mustChangePassword;

  AuthenticatedUser copyWith({
    String? accountId,
    String? email,
    String? fullName,
    String? role,
    String? accountStatus,
    String? buildingId,
    bool? mustChangePassword,
  }) {
    return AuthenticatedUser(
      accountId: accountId ?? this.accountId,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
      buildingId: buildingId ?? this.buildingId,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }
}

